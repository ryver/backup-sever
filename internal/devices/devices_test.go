package devices

import (
	"context"
	"testing"
)

func TestComputeIdentity(t *testing.T) {
	d := Device{UUID: "abc", Serial: "123", TotalBytes: 1000, Filesystem: "ext4"}
	d.ComputeIdentity()
	if d.Identity == "unknown" {
		t.Fatal("identidade não deveria ser unknown")
	}
	if !contains(d.Identity, "uuid=abc") {
		t.Fatalf("identidade faltando uuid: %s", d.Identity)
	}
}

func TestDiscover(t *testing.T) {
	devs, err := Discover(context.Background())
	if err != nil {
		t.Skipf("descoberta indisponível: %v", err)
	}
	for i := range devs {
		devs[i].ComputeIdentity()
	}
	t.Logf("dispositivos encontrados: %d", len(devs))
}

func contains(s, sub string) bool {
	return len(s) >= len(sub) && (s == sub || len(s) > 0 && index(s, sub) >= 0)
}

func index(s, sub string) int {
	for i := 0; i+len(sub) <= len(s); i++ {
		if s[i:i+len(sub)] == sub {
			return i
		}
	}
	return -1
}
