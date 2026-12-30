package report

import _ "embed"

// DefaultLogo é o logo padrão de e-mails e PDFs (160 px, fundo transparente), usada no tema BritoBackup quando não há logo próprio.
//
//go:embed assets/logo-britobackup.png
var DefaultLogo []byte
