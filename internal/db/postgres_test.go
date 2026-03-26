package db_test

import (
	"context"
	"os"
	"testing"

	"github.com/BerkAkipek/anomalyDetector/internal/db"
)

func TestDatabaseConnection(t *testing.T) {
	defaults := map[string]string{
		"POSTGRES_USER":     "anomaly",
		"POSTGRES_PASSWORD": "changeme",
		"POSTGRES_HOST":     "localhost",
		"POSTGRES_PORT":     "5432",
		"POSTGRES_DB":       "anomaly_detector",
	}
	for k, v := range defaults {
		if os.Getenv(k) == "" {
			t.Setenv(k, v)
		}
	}

	ctx := context.Background()

	pool, err := db.NewPool(ctx)
	if err != nil {
		t.Fatalf("connection smoke test failed: %v", err)
	}
	defer pool.Close()

	if err := pool.Ping(ctx); err != nil {
		t.Fatalf("ping failed after pool creation: %v", err)
	}

	t.Log("smoke test passed: database reachable and responding")
}
