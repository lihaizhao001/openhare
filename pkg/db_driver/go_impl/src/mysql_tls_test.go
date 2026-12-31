package main

import (
	"crypto/tls"
	"encoding/pem"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestMySQLVerifiedTLS(t *testing.T) {
	server := httptest.NewTLSServer(nil)
	defer server.Close()
	addr := server.Listener.Addr().String()
	dsn := "user@tcp(" + addr + ")/?tls=true"
	path := filepath.Join(t.TempDir(), "测试 + CA.pem")
	ca := "&openhareCA=" + url.QueryEscape(path)
	if _, err := mysqlConfig(dsn + ca); err == nil {
		t.Fatal("missing CA accepted")
	}
	for _, data := range [][]byte{
		[]byte("invalid"),
		server.Certificate().Raw,
		pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: server.Certificate().Raw}),
	} {
		if err := os.WriteFile(path, data, 0600); err != nil {
			t.Fatal(err)
		}
		if string(data) == "invalid" {
			if _, err := mysqlConfig(dsn + ca); err == nil {
				t.Fatal("malformed CA accepted")
			}
			continue
		}
		for _, tc := range []struct {
			options string
			wantOK  bool
		}{
			{"", false},
			{ca, true},
			{ca + "&openhareServerName=wrong.invalid", false},
			{ca + "&openhareServerName=example.com", true},
			{"&openhareVerifyCA=true&openhareServerName=wrong.invalid", false},
			{ca + "&openhareVerifyCA=true&openhareServerName=wrong.invalid", true},
		} {
			cfg, err := mysqlConfig(dsn + tc.options)
			if err != nil {
				t.Fatal(err)
			}
			verifyCA := strings.Contains(tc.options, "openhareVerifyCA=true")
			if len(cfg.Params) != 0 || cfg.TLS.InsecureSkipVerify != verifyCA ||
				(cfg.TLS.VerifyConnection != nil) != verifyCA || cfg.AllowFallbackToPlaintext {
				t.Fatal("unexpected SQL parameters or insecure configuration")
			}
			conn, err := tls.Dial("tcp", addr, cfg.TLS)
			if err == nil {
				conn.Close()
			}
			if (err == nil) != tc.wantOK {
				t.Errorf("options %q: unexpected TLS result: %v", tc.options, err)
			}
		}
	}
}

func TestMySQLTLSFallback(t *testing.T) {
	for _, mode := range []string{"preferred", "skip-verify"} {
		cfg, err := mysqlConfig("user@tcp(localhost:3306)/?tls=" + mode)
		if err != nil {
			t.Fatal(err)
		}
		if cfg.TLS == nil || !cfg.TLS.InsecureSkipVerify || cfg.AllowFallbackToPlaintext != (mode == "preferred") {
			t.Fatalf("unexpected TLS policy for %s", mode)
		}
	}
}
