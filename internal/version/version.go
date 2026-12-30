// Package version expõe a versão do BritoBackup (injetada no build via -ldflags).
package version

// Version é sobrescrita no build: -ldflags "-X github.com/ryver/BritoBackup/internal/version.Version=1.2.3".
var Version = "0.0.99"

const Name = "BritoBackup"
