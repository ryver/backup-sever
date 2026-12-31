// Package devices descobre dispositivos de armazenamento conectados ao agente e cria uma identidade persistente.
package devices

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"os/exec"
	"runtime"
	"sort"
	"strconv"
	"strings"
)

// Device descreve um dispositivo de armazenamento.
type Device struct {
	ID          string `json:"id"`
	Vendor      string `json:"vendor"`
	Model       string `json:"model"`
	Serial      string `json:"serial"`
	UUID        string `json:"uuid"`
	PartitionID string `json:"partition_id"`
	Type        string `json:"type"` // disk, part, removable, network
	Media       string `json:"media"` // hdd, ssd, removable, unknown
	Connection  string `json:"connection"` // internal, usb, network
	Filesystem  string `json:"filesystem"`
	Mountpoint  string `json:"mountpoint"`
	DriveLetter string `json:"drive_letter"`
	TotalBytes  int64  `json:"total_bytes"`
	UsedBytes   int64  `json:"used_bytes"`
	FreeBytes   int64  `json:"free_bytes"`
	Removable   bool   `json:"removable"`
	ReadOnly    bool   `json:"read_only"`
	Identity    string `json:"identity"`
	Conflict    bool   `json:"conflict"`
}

// Identity compõe um identificador persistente a partir dos atributos disponíveis.
func (d *Device) ComputeIdentity() {
	parts := []string{}
	if d.UUID != "" {
		parts = append(parts, "uuid="+d.UUID)
	}
	if d.Serial != "" {
		parts = append(parts, "serial="+d.Serial)
	}
	if d.PartitionID != "" {
		parts = append(parts, "part="+d.PartitionID)
	}
	if d.Vendor != "" {
		parts = append(parts, "vendor="+d.Vendor)
	}
	if d.Model != "" {
		parts = append(parts, "model="+d.Model)
	}
	if d.TotalBytes > 0 {
		parts = append(parts, "size="+strconv.FormatInt(d.TotalBytes, 10))
	}
	if d.Filesystem != "" {
		parts = append(parts, "fs="+d.Filesystem)
	}
	d.Identity = strings.Join(parts, "|")
	if d.Identity == "" {
		d.Identity = "unknown"
	}
}

// Discover lista os dispositivos de armazenamento da máquina.
func Discover(ctx context.Context) ([]Device, error) {
	switch runtime.GOOS {
	case "linux":
		return discoverLinux(ctx)
	case "windows":
		return discoverWindows(ctx)
	default:
		return nil, fmt.Errorf("sistema operacional não suportado: %s", runtime.GOOS)
	}
}

// discoverLinux usa lsblk.
func discoverLinux(ctx context.Context) ([]Device, error) {
	out, err := exec.CommandContext(ctx, "lsblk", "-J", "-b", "-o", "NAME,TYPE,MOUNTPOINT,SIZE,FSTYPE,UUID,LABEL,MODEL,SERIAL,VENDOR,RM,RO").Output()
	if err != nil {
		return nil, fmt.Errorf("lsblk: %w", err)
	}
	var parsed struct {
		Blockdevices []struct {
			Name       string `json:"name"`
			Type       string `json:"type"`
			Mountpoint string `json:"mountpoint"`
			Size       int64  `json:"size"`
			Fstype     string `json:"fstype"`
			UUID       string `json:"uuid"`
			Label      string `json:"label"`
			Model      string `json:"model"`
			Serial     string `json:"serial"`
			Vendor     string `json:"vendor"`
			RM         bool   `json:"rm"`
			RO         bool   `json:"ro"`
			Children   []struct {
				Name       string `json:"name"`
				Type       string `json:"type"`
				Mountpoint string `json:"mountpoint"`
				Size       int64  `json:"size"`
				Fstype     string `json:"fstype"`
				UUID       string `json:"uuid"`
				Label      string `json:"label"`
				Model      string `json:"model"`
				Serial     string `json:"serial"`
				Vendor     string `json:"vendor"`
				RM         bool   `json:"rm"`
				RO         bool   `json:"ro"`
			} `json:"children"`
		} `json:"blockdevices"`
	}
	if err := json.Unmarshal(out, &parsed); err != nil {
		return nil, fmt.Errorf("parse lsblk: %w", err)
	}

	var devs []Device
	add := func(name, typ, mount string, size int64, fs, uuid, model, serial, vendor string, rm, ro bool) {
		d := Device{
			ID:         "/dev/" + name,
			Vendor:     strings.TrimSpace(vendor),
			Model:      strings.TrimSpace(model),
			Serial:     strings.TrimSpace(serial),
			UUID:       strings.TrimSpace(uuid),
			Type:       typ,
			Filesystem: strings.TrimSpace(fs),
			Mountpoint: strings.TrimSpace(mount),
			TotalBytes: size,
			Removable:  rm,
			ReadOnly:   ro,
		}
		if rm {
			d.Media = "removable"
			d.Connection = "usb"
		} else {
			d.Media = "disk"
			d.Connection = "internal"
		}
		if typ == "part" {
			d.Type = "partition"
		}
		d.ComputeIdentity()
		devs = append(devs, d)
	}

	for _, bd := range parsed.Blockdevices {
		add(bd.Name, bd.Type, bd.Mountpoint, bd.Size, bd.Fstype, bd.UUID, bd.Model, bd.Serial, bd.Vendor, bd.RM, bd.RO)
		for _, ch := range bd.Children {
			add(ch.Name, ch.Type, ch.Mountpoint, ch.Size, ch.Fstype, ch.UUID, ch.Model, ch.Serial, ch.Vendor, ch.RM, ch.RO)
		}
	}
	// espaço usado/livre via df para pontos de montagem
	fillSpaceLinux(devs)
	sort.Slice(devs, func(i, j int) bool { return devs[i].ID < devs[j].ID })
	return devs, nil
}

func fillSpaceLinux(devs []Device) {
	out, err := exec.Command("df", "-B1").Output()
	if err != nil {
		return
	}
	scanner := bufio.NewScanner(bytes.NewReader(out))
	scanner.Scan() // header
	for scanner.Scan() {
		fields := strings.Fields(scanner.Text())
		if len(fields) < 6 {
			continue
		}
		mount := fields[5]
		total, _ := strconv.ParseInt(fields[1], 10, 64)
		used, _ := strconv.ParseInt(fields[2], 10, 64)
		free, _ := strconv.ParseInt(fields[3], 10, 64)
		for i := range devs {
			if devs[i].Mountpoint == mount {
				devs[i].TotalBytes = total
				devs[i].UsedBytes = used
				devs[i].FreeBytes = free
			}
		}
	}
}

// discoverWindows usa PowerShell.
func discoverWindows(ctx context.Context) ([]Device, error) {
	script := `Get-PhysicalDisk | Select-Object FriendlyName,SerialNumber,Size,MediaType,BusType | ConvertTo-Json -Compress`
	out, err := exec.CommandContext(ctx, "powershell", "-NoProfile", "-Command", script).Output()
	if err != nil {
		return nil, fmt.Errorf("powershell: %w", err)
	}
	var disks []struct {
		FriendlyName string `json:"FriendlyName"`
		SerialNumber string `json:"SerialNumber"`
		Size         int64  `json:"Size"`
		MediaType    string `json:"MediaType"`
		BusType      string `json:"BusType"`
	}
	// PowerShell pode retornar objeto único
	if err := json.Unmarshal(out, &disks); err != nil {
		var single struct {
			FriendlyName string `json:"FriendlyName"`
			SerialNumber string `json:"SerialNumber"`
			Size         int64  `json:"Size"`
			MediaType    string `json:"MediaType"`
			BusType      string `json:"BusType"`
		}
		if err2 := json.Unmarshal(out, &single); err2 != nil {
			return nil, fmt.Errorf("parse: %w", err)
		}
		disks = append(disks, single)
	}
	var devs []Device
	for i, d := range disks {
		dev := Device{
			ID:      fmt.Sprintf("disk%d", i),
			Model:   strings.TrimSpace(d.FriendlyName),
			Serial:  strings.TrimSpace(d.SerialNumber),
			TotalBytes: d.Size,
		}
		mt := strings.ToLower(d.MediaType)
		if strings.Contains(mt, "ssd") {
			dev.Media = "ssd"
		} else if strings.Contains(mt, "hdd") {
			dev.Media = "hdd"
		} else {
			dev.Media = "unknown"
		}
		bt := strings.ToLower(d.BusType)
		if strings.Contains(bt, "usb") {
			dev.Connection = "usb"
			dev.Removable = true
		} else {
			dev.Connection = "internal"
		}
		dev.Type = "disk"
		dev.ComputeIdentity()
		devs = append(devs, dev)
	}
	// volumes
	volScript := `Get-Volume | Select-Object DriveLetter,FileSystem,Size,SizeRemaining,Path | ConvertTo-Json -Compress`
	vout, _ := exec.CommandContext(ctx, "powershell", "-NoProfile", "-Command", volScript).Output()
	var vols []struct {
		DriveLetter string `json:"DriveLetter"`
		Filesystem  string `json:"FileSystem"`
		Size        int64  `json:"Size"`
		SizeRemain  int64  `json:"SizeRemaining"`
		Path        string `json:"Path"`
	}
	json.Unmarshal(vout, &vols)
	for _, v := range vols {
		if v.DriveLetter == "" {
			continue
		}
		dev := Device{
			ID:          "vol-" + v.DriveLetter,
			DriveLetter: v.DriveLetter + ":",
			Filesystem:  v.Filesystem,
			Mountpoint:  v.DriveLetter + ":\\",
			TotalBytes:  v.Size,
			FreeBytes:   v.SizeRemain,
			UsedBytes:   v.Size - v.SizeRemain,
			Type:        "volume",
			Media:       "unknown",
			Connection:  "internal",
		}
		dev.ComputeIdentity()
		devs = append(devs, dev)
	}
	return devs, nil
}

// DetectConflicts marca dispositivos com identidade igual ou conflitante.
func DetectConflicts(devs []Device) {
	seen := map[string]int{}
	for i := range devs {
		if devs[i].Identity == "unknown" {
			continue
		}
		if _, ok := seen[devs[i].Identity]; ok {
			devs[i].Conflict = true
		} else {
			seen[devs[i].Identity] = i
		}
	}
}
