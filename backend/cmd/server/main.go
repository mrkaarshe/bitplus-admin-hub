// Command server runs the BitPlus exchange API.
package main

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"log"
	"net/http"
	"os/signal"
	"syscall"
	"time"

	"bitplus/internal/api"
	"bitplus/internal/config"
	"bitplus/internal/notify"
	"bitplus/internal/store"
)

func main() {
	cfg := config.Load()

	if cfg.JWTSecret == "" {
		// Usable for local development only: tokens stop working on restart.
		b := make([]byte, 32)
		if _, err := rand.Read(b); err != nil {
			log.Fatal(err)
		}
		cfg.JWTSecret = hex.EncodeToString(b)
		log.Print("WARNING: JWT_SECRET is not set; using a random secret (all sessions end when the server restarts)")
	} else if len(cfg.JWTSecret) < 32 {
		log.Fatal("JWT_SECRET must be at least 32 characters")
	}

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	st, err := store.Open(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Fatal(err)
	}
	defer st.Close()

	if err := st.Migrate(ctx); err != nil {
		log.Fatalf("migrate: %v", err)
	}
	if cfg.AdminPhone != "" && cfg.AdminPin != "" {
		phone, err := store.NormalizePhone(cfg.AdminPhone)
		if err != nil {
			log.Fatalf("ADMIN_PHONE: %v", err)
		}
		hash, err := api.HashPin(cfg.AdminPin)
		if err != nil {
			log.Fatalf("ADMIN_PIN: %v", err)
		}
		if err := st.EnsureAdmin(ctx, phone, hash, cfg.AdminName); err != nil {
			log.Fatalf("create admin: %v", err)
		}
	}
	if cfg.SeedDemo {
		if err := st.SeedDemo(ctx); err != nil {
			log.Fatalf("seed demo data: %v", err)
		}
	}

	srv := &http.Server{
		Addr:              ":" + cfg.Port,
		Handler:           api.New(cfg, st, notify.New(cfg)).Router(),
		ReadHeaderTimeout: 10 * time.Second,
	}
	go func() {
		log.Printf("BitPlus listening on http://localhost:%s", cfg.Port)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Fatal(err)
		}
	}()

	<-ctx.Done()
	log.Print("shutting down…")
	shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := srv.Shutdown(shutdownCtx); err != nil {
		log.Printf("shutdown: %v", err)
	}
}
