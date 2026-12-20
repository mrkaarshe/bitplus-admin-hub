// Package config reads settings from the environment (and an optional .env file).
package config

import (
	"bufio"
	"os"
	"strconv"
	"strings"
	"time"
)

type Config struct {
	Port        string
	DatabaseURL string
	JWTSecret   string
	TokenTTL    time.Duration
	// CustomerTokenTTL is longer: phones stay signed in, staff browsers do not.
	CustomerTokenTTL time.Duration
	CORSOrigin       string

	AdminPhone string
	AdminPin   string
	AdminName  string
	SeedDemo   bool

	SMTPHost string
	SMTPPort string
	SMTPUser string
	SMTPPass string
	SMTPFrom string

	FirebaseCredentialsFile string

	// WaafiEnabled turns on automatic WaafiPay prompts. Off (the default) means
	// every payment is manual: the customer pays, staff verify.
	WaafiEnabled bool
	// WaafiPay endpoint; the merchant credentials live in the BitPlus Config record.
	WaafiURL string
}

func Load() Config {
	loadDotEnv(".env")
	return Config{
		Port:             env("PORT", "8080"),
		DatabaseURL:      env("DATABASE_URL", "postgres://postgres:postgres@localhost:5432/bitplus?sslmode=disable"),
		JWTSecret:        env("JWT_SECRET", ""),
		TokenTTL:         hours("TOKEN_TTL_HOURS", 72),
		CustomerTokenTTL: hours("CUSTOMER_TOKEN_TTL_HOURS", 30*24),
		CORSOrigin:       env("CORS_ORIGIN", "*"),

		AdminPhone: env("ADMIN_PHONE", ""),
		AdminPin:   env("ADMIN_PIN", ""),
		AdminName:  env("ADMIN_NAME", "BitPlus Admin"),
		SeedDemo:   env("SEED_DEMO", "") == "true",

		SMTPHost: env("SMTP_HOST", ""),
		SMTPPort: env("SMTP_PORT", "587"),
		SMTPUser: env("SMTP_USER", ""),
		SMTPPass: env("SMTP_PASS", ""),
		SMTPFrom: env("SMTP_FROM", ""),

		FirebaseCredentialsFile: env("FIREBASE_CREDENTIALS_FILE", ""),
		WaafiEnabled:            env("WAAFI_ENABLED", "") == "true",
		WaafiURL:                env("WAAFI_API_URL", "https://api.waafipay.net/asm"),
	}
}

// hours reads a positive number of hours, or returns the fallback.
func hours(key string, fallback int) time.Duration {
	n, _ := strconv.Atoi(env(key, ""))
	if n <= 0 {
		n = fallback
	}
	return time.Duration(n) * time.Hour
}

func env(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

// loadDotEnv sets KEY=VALUE pairs from path for keys not already in the
// environment. A missing file is fine.
func loadDotEnv(path string) {
	f, err := os.Open(path)
	if err != nil {
		return
	}
	defer f.Close()
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "" || strings.HasPrefix(line, "#") {
			continue
		}
		k, v, ok := strings.Cut(line, "=")
		if !ok {
			continue
		}
		k, v = strings.TrimSpace(k), strings.Trim(strings.TrimSpace(v), `"'`)
		if _, set := os.LookupEnv(k); !set {
			os.Setenv(k, v)
		}
	}
}
