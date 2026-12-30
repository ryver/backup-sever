//go:build !windows

// Command britobackup-identidade existe apenas para Windows.
package main

import "fmt"

func main() {
	fmt.Println("britobackup-identidade está disponível somente no Windows.")
}
