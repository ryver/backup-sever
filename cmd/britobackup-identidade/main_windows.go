//go:build windows

// Command britobackup-identidade mostra o hostname real da máquina numa janela
// pequena, com um botão para copiar o nome. O instalador do agente cria um
// atalho na área de trabalho com o hostname como nome.
package main

import (
	"os"
	"runtime"
	"syscall"
	"unsafe"
)

var (
	user32   = syscall.NewLazyDLL("user32.dll")
	kernel32 = syscall.NewLazyDLL("kernel32.dll")
	gdi32    = syscall.NewLazyDLL("gdi32.dll")

	procRegisterClassExW   = user32.NewProc("RegisterClassExW")
	procCreateWindowExW    = user32.NewProc("CreateWindowExW")
	procDefWindowProcW     = user32.NewProc("DefWindowProcW")
	procShowWindow         = user32.NewProc("ShowWindow")
	procUpdateWindow       = user32.NewProc("UpdateWindow")
	procGetMessageW        = user32.NewProc("GetMessageW")
	procTranslateMessage   = user32.NewProc("TranslateMessage")
	procDispatchMessageW   = user32.NewProc("DispatchMessageW")
	procPostQuitMessage    = user32.NewProc("PostQuitMessage")
	procSetWindowTextW     = user32.NewProc("SetWindowTextW")
	procGetSystemMetrics   = user32.NewProc("GetSystemMetrics")
	procAdjustWindowRectEx = user32.NewProc("AdjustWindowRectEx")
	procSendMessageW       = user32.NewProc("SendMessageW")
	procOpenClipboard      = user32.NewProc("OpenClipboard")
	procEmptyClipboard     = user32.NewProc("EmptyClipboard")
	procSetClipboardData   = user32.NewProc("SetClipboardData")
	procCloseClipboard     = user32.NewProc("CloseClipboard")
	procGetStockObject     = gdi32.NewProc("GetStockObject")
	procCreateFontW        = gdi32.NewProc("CreateFontW")
	procGlobalAlloc        = kernel32.NewProc("GlobalAlloc")
	procGlobalLock         = kernel32.NewProc("GlobalLock")
	procGlobalUnlock       = kernel32.NewProc("GlobalUnlock")
	procGetModuleHandleW   = kernel32.NewProc("GetModuleHandleW")
)

const (
	wsOverlapped   = 0x00000000
	wsCaption      = 0x00C00000
	wsSysMenu      = 0x00080000
	wsVisible      = 0x10000000
	wsChild        = 0x40000000
	wsTabStop      = 0x00010000
	wsExClientEdge = 0x00000200
	esReadOnly     = 0x0800
	esCenter       = 0x0001
	ssCenter       = 0x0001
	bsPushButton   = 0x00000000
	wmDestroy      = 0x0002
	wmCommand      = 0x0111
	wmSetFont      = 0x0030
	cfUnicodeText  = 13
	gmemMoveable   = 0x0002
	swShow         = 5
	colorBtnFace   = 15
	defaultGUIFont = 17
	idCopyButton   = 101
	fwBold         = 700
)

type wndClassEx struct {
	cbSize        uint32
	style         uint32
	lpfnWndProc   uintptr
	cbClsExtra    int32
	cbWndExtra    int32
	hInstance     uintptr
	hIcon         uintptr
	hCursor       uintptr
	hbrBackground uintptr
	lpszMenuName  *uint16
	lpszClassName *uint16
	hIconSm       uintptr
}

type msg struct {
	hwnd    uintptr
	message uint32
	wParam  uintptr
	lParam  uintptr
	time    uint32
	pt      struct{ x, y int32 }
}

type point struct{ x, y int32 }
type rect struct{ left, top, right, bottom int32 }

var (
	hostname   string
	editHwnd   uintptr
	statusHwnd uintptr
	mainHwnd   uintptr
	statusFont uintptr
	hostFont   uintptr
)

func utf16(s string) []uint16 {
	u, err := syscall.UTF16FromString(s)
	if err != nil {
		return []uint16{0}
	}
	return u
}

func copyToClipboard(hwnd uintptr, text string) bool {
	u := syscall.StringToUTF16(text)
	size := uintptr(len(u)) * 2
	for tries := 0; tries < 10; tries++ {
		r, _, _ := procOpenClipboard.Call(hwnd)
		if r != 0 {
			break
		}
		runtime.Gosched()
		if tries == 9 {
			return false
		}
	}
	defer procCloseClipboard.Call()
	procEmptyClipboard.Call()
	h, _, _ := procGlobalAlloc.Call(gmemMoveable, size)
	if h == 0 {
		return false
	}
	p, _, _ := procGlobalLock.Call(h)
	if p == 0 {
		return false
	}
	dst := unsafe.Slice((*uint16)(unsafe.Pointer(p)), len(u))
	copy(dst, u)
	procGlobalUnlock.Call(h)
	r, _, _ := procSetClipboardData.Call(cfUnicodeText, h)
	return r != 0
}

func wndProc(hwnd uintptr, m uint32, wParam, lParam uintptr) uintptr {
	switch m {
	case wmCommand:
		if wParam&0xffff == idCopyButton {
			if copyToClipboard(hwnd, hostname) {
				procSetWindowTextW.Call(statusHwnd, uintptr(unsafe.Pointer(&utf16("Hostname copiado para a área de transferência.")[0])))
			} else {
				procSetWindowTextW.Call(statusHwnd, uintptr(unsafe.Pointer(&utf16("Não foi possível copiar. Selecione o nome e use Ctrl+C.")[0])))
			}
			return 0
		}
	case wmDestroy:
		procPostQuitMessage.Call(0)
		return 0
	}
	r, _, _ := procDefWindowProcW.Call(hwnd, uintptr(m), wParam, lParam)
	return r
}

func main() {
	var err error
	hostname, err = os.Hostname()
	if err != nil || hostname == "" {
		hostname = "hostname indisponível"
	}

	hInst, _, _ := procGetModuleHandleW.Call(0)
	className := utf16("BritoBackupIdentidade")
	title := utf16("BritoBackup - Identificação da máquina")

	wc := wndClassEx{
		cbSize:        uint32(unsafe.Sizeof(wndClassEx{})),
		lpfnWndProc:   syscall.NewCallback(wndProc),
		hInstance:     hInst,
		hbrBackground: colorBtnFace + 1,
		lpszClassName: &className[0],
	}
	atom, _, _ := procRegisterClassExW.Call(uintptr(unsafe.Pointer(&wc)))
	if atom == 0 {
		return
	}

	style := uintptr(wsOverlapped | wsCaption | wsSysMenu)
	r := rect{0, 0, 420, 200}
	procAdjustWindowRectEx.Call(uintptr(unsafe.Pointer(&r)), style, 0, 0)
	sw, _, _ := procGetSystemMetrics.Call(0) // SM_CXSCREEN
	sh, _, _ := procGetSystemMetrics.Call(1) // SM_CYSCREEN
	w := int(r.right - r.left)
	h := int(r.bottom - r.top)
	x := (int(sw) - w) / 2
	y := (int(sh) - h) / 2

	hwnd, _, _ := procCreateWindowExW.Call(
		0,
		uintptr(unsafe.Pointer(&className[0])),
		uintptr(unsafe.Pointer(&title[0])),
		style,
		uintptr(x), uintptr(y), uintptr(w), uintptr(h),
		0, 0, hInst, 0,
	)
	if hwnd == 0 {
		return
	}
	mainHwnd = hwnd

	// Fontes: padrão do Windows para os textos e uma maior/negrito para o hostname.
	guiFont, _, _ := procGetStockObject.Call(defaultGUIFont)
	fontHeight := int32(-26)
	hostFont, _, _ = procCreateFontW.Call(
		uintptr(fontHeight), 0, 0, 0, fwBold, 0, 0, 0,
		1, 0, 0, 5, 0, uintptr(unsafe.Pointer(&utf16("Segoe UI")[0])),
	)
	if hostFont == 0 {
		hostFont = guiFont
	}
	statusFont = guiFont

	label := utf16("Hostname desta máquina:")
	labelHwnd, _, _ := procCreateWindowExW.Call(0,
		uintptr(unsafe.Pointer(&utf16("STATIC")[0])),
		uintptr(unsafe.Pointer(&label[0])),
		wsChild|wsVisible,
		20, 18, 380, 20, hwnd, 0, hInst, 0)
	procSendMessageW.Call(labelHwnd, wmSetFont, guiFont, 1)

	editHwnd, _, _ = procCreateWindowExW.Call(wsExClientEdge,
		uintptr(unsafe.Pointer(&utf16("EDIT")[0])),
		uintptr(unsafe.Pointer(&utf16(hostname)[0])),
		wsChild|wsVisible|wsTabStop|esReadOnly|esCenter,
		20, 44, 380, 44, hwnd, 0, hInst, 0)
	procSendMessageW.Call(editHwnd, wmSetFont, hostFont, 1)

	buttonText := utf16("Copiar hostname")
	buttonHwnd, _, _ := procCreateWindowExW.Call(0,
		uintptr(unsafe.Pointer(&utf16("BUTTON")[0])),
		uintptr(unsafe.Pointer(&buttonText[0])),
		wsChild|wsVisible|wsTabStop|bsPushButton,
		20, 104, 380, 36, hwnd, idCopyButton, hInst, 0)
	procSendMessageW.Call(buttonHwnd, wmSetFont, guiFont, 1)

	statusHwnd, _, _ = procCreateWindowExW.Call(0,
		uintptr(unsafe.Pointer(&utf16("STATIC")[0])),
		uintptr(unsafe.Pointer(&utf16("")[0])),
		wsChild|wsVisible|ssCenter,
		20, 156, 380, 20, hwnd, 0, hInst, 0)
	procSendMessageW.Call(statusHwnd, wmSetFont, statusFont, 1)

	procShowWindow.Call(hwnd, swShow)
	procUpdateWindow.Call(hwnd)

	var m msg
	for {
		r, _, _ := procGetMessageW.Call(uintptr(unsafe.Pointer(&m)), 0, 0, 0)
		if int32(r) <= 0 {
			break
		}
		procTranslateMessage.Call(uintptr(unsafe.Pointer(&m)))
		procDispatchMessageW.Call(uintptr(unsafe.Pointer(&m)))
	}
}
