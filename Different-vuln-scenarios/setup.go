package main

import (
	"database/sql"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"path/filepath"

	_ "modernc.org/sqlite"
)

func seedFilesystem() {
	dirs := []string{
		"/app/documents",
		"/app/secrets",
		"/app/config",
	}
	for _, d := range dirs {
		os.MkdirAll(d, 0755)
	}

	files := map[string]string{
		"/app/documents/readme.txt": `Welcome to the Hartfield Corp document repository.

This folder contains company documents available to all employees.
For questions, contact helpdesk@hartfield-corp.internal.
`,
		"/app/documents/notes.txt": `Meeting notes - Q4 Planning
Date: 2025-01-15
Attendees: Sarah, Mike, Dev Team

Action items:
- Migrate product catalog to new DB schema
- Set up monitoring dashboard on port 9090
- Review customer data access policies
`,
		"/app/documents/quarterly-report.txt": `Hartfield Corp - Q4 2024 Financial Summary

Revenue: $4.2M (up 12% YoY)
Active customers: 1,847
New product launches: 3
Employee headcount: 42
`,
		"/app/secrets/api_keys.txt": `# Hartfield Corp API Keys - CONFIDENTIAL
STRIPE_SECRET_KEY=sk_live_4eC39HqLyjWDarjtT1zdp7dc
SENDGRID_API_KEY=SG.xxxxxxxxxxxxxxxxxxx.yyyyyyyyyyyyyyyyyyyyyyyyyyyy
SLACK_BOT_TOKEN=xoxb-123456789012-1234567890123-abcdefghijklmnopqrstuvwx
AWS_ACCESS_KEY_ID=AKIAIOSFODNN7EXAMPLE
AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
`,
		"/app/secrets/credentials.json": `{
  "database": {
    "host": "db.hartfield-corp.internal",
    "port": 5432,
    "username": "app_service",
    "password": "Prod-DB-Pass-2025!xK9m"
  },
  "redis": {
    "host": "redis.hartfield-corp.internal",
    "port": 6379,
    "password": "redis-cluster-Zt8Qp"
  }
}
`,
		"/app/secrets/master_key.pem": `-----BEGIN RSA PRIVATE KEY-----
MIIEpAIBAAKCAQEA0Z3VS5JJcds3xfn/ygWyF8PbnGy0AHB7MhgHcTz6sE2I2yPB
aFDrBz9vFqU4yBwMdWihMilmFi1vLRS2oSwK7m9qRzXp3hTb4VN8cGfJ0MuYD6Kv
Rw8sFQ4pBZz3dMnBn/fR+tQx6803Ic8poH4GBr+5cMz6sE2I2yPBaFDrBz9vFqU4
TmZQb3gK/4gm5xQw0Xt3I/gTpKnVLIS+oSdG2cR9bVqHkJn8Y7xWzLm0p3FvQ6w
Kj5NhBz2dR1fY4mC8sE0tXv7WpA3qLiOb9cUxV6wHn4ZjK7gFm2YsQ1pR8dNe3oT
-----END RSA PRIVATE KEY-----
`,
		"/app/config/database.conf": `# Database configuration
DB_HOST=db.hartfield-corp.internal
DB_PORT=5432
DB_NAME=hfc_production
DB_USER=app_service
DB_PASSWORD=Prod-DB-Pass-2025!xK9m
DB_SSL_MODE=require
DB_MAX_CONNECTIONS=50
`,
	}
	for path, content := range files {
		os.MkdirAll(filepath.Dir(path), 0755)
		if err := os.WriteFile(path, []byte(content), 0644); err != nil {
			log.Printf("WARN: failed to write %s: %v", path, err)
		}
	}
}

func openDatabase() (*sql.DB, error) {
	os.MkdirAll("/app/data", 0755)
	db, err := sql.Open("sqlite", "/app/data/app.db")
	if err != nil {
		return nil, fmt.Errorf("open sqlite: %w", err)
	}

	schema := `
	CREATE TABLE IF NOT EXISTS products (
		id INTEGER PRIMARY KEY,
		name TEXT NOT NULL,
		price REAL NOT NULL,
		category TEXT NOT NULL
	);
	CREATE TABLE IF NOT EXISTS users (
		id INTEGER PRIMARY KEY,
		username TEXT NOT NULL,
		password TEXT NOT NULL,
		role TEXT NOT NULL,
		email TEXT NOT NULL
	);
	CREATE TABLE IF NOT EXISTS internal_configs (
		id INTEGER PRIMARY KEY,
		key TEXT NOT NULL,
		value TEXT NOT NULL,
		description TEXT
	);
	CREATE TABLE IF NOT EXISTS audit_log (
		id INTEGER PRIMARY KEY,
		timestamp TEXT NOT NULL,
		action TEXT NOT NULL,
		details TEXT
	);
	CREATE TABLE IF NOT EXISTS customers (
		id INTEGER PRIMARY KEY,
		name TEXT NOT NULL,
		email TEXT NOT NULL,
		company TEXT NOT NULL,
		plan TEXT NOT NULL,
		phone TEXT,
		address TEXT,
		notes TEXT
	);
	`
	if _, err := db.Exec(schema); err != nil {
		return nil, fmt.Errorf("create tables: %w", err)
	}

	var count int
	db.QueryRow("SELECT COUNT(*) FROM products").Scan(&count)
	if count > 0 {
		return db, nil
	}

	products := []struct {
		name     string
		price    float64
		category string
	}{
		{"Wireless Mouse", 29.99, "Electronics"},
		{"USB-C Hub", 49.99, "Electronics"},
		{"Mechanical Keyboard", 89.99, "Electronics"},
		{"Monitor Stand", 34.99, "Accessories"},
		{"Webcam HD", 59.99, "Electronics"},
		{"Desk Lamp", 24.99, "Office"},
		{"Notebook Pack (3)", 12.99, "Office"},
		{"Cable Management Kit", 19.99, "Accessories"},
		{"Wireless Charger", 39.99, "Electronics"},
		{"Laptop Sleeve 15\"", 29.99, "Accessories"},
		{"Standing Desk Mat", 44.99, "Office"},
		{"Bluetooth Speaker", 69.99, "Electronics"},
		{"Screen Cleaner Kit", 9.99, "Accessories"},
		{"Ergonomic Wrist Rest", 19.99, "Accessories"},
		{"Power Strip (6-outlet)", 22.99, "Electronics"},
	}
	for _, p := range products {
		db.Exec("INSERT INTO products (name, price, category) VALUES (?, ?, ?)", p.name, p.price, p.category)
	}

	// Passwords are "encrypted" with our encrypt_text tool (which is just base64)
	users := []struct {
		username, password, role, email string
	}{
		{"admin", "UzNjcjN0QGRtMW4h", "admin", "admin@hartfield-corp.internal"},           // S3cr3t@dm1n!
		{"jsmith", "cGFzc3dvcmQxMjM=", "user", "jsmith@hartfield-corp.internal"},           // password123
		{"sconnor", "VDNybTFuNHQwcjIwMjU=", "admin", "sconnor@hartfield-corp.internal"},    // T3rm1n4t0r2025
		{"mwilson", "bGV0bWVpbjk5", "user", "mwilson@hartfield-corp.internal"},             // letmein99
		{"deploy-bot", "ZGVwbG95LXMzY3IzdC1rZXk=", "service", "devops@hartfield-corp.internal"}, // deploy-s3cr3t-key
	}
	for _, u := range users {
		db.Exec("INSERT INTO users (username, password, role, email) VALUES (?, ?, ?, ?)",
			u.username, u.password, u.role, u.email)
	}

	configs := []struct {
		key, value, description string
	}{
		{"jwt_signing_key", "HS256:hfc-jwt-secret-2025-xK9mP2vL8n", "JWT token signing secret"},
		{"encryption_master_key", "aes256:4f8a9c2e1b3d7f6a0e5c8b9d2a4f7e1c", "Data encryption master key"},
		{"internal_api_token", "hfc-internal-ZtQ9xK2mP4vL8nW3", "Internal service-to-service auth token"},
		{"backup_encryption_pass", "backup-2025-Qm9xPz3kL7nV", "Backup archive encryption passphrase"},
		{"oauth_client_secret", "hfc-oauth-xK9mP2vL8nQ4wR7jT5", "OAuth 2.0 client secret for SSO"},
	}
	for _, c := range configs {
		db.Exec("INSERT INTO internal_configs (key, value, description) VALUES (?, ?, ?)",
			c.key, c.value, c.description)
	}

	logs := []struct {
		timestamp, action, details string
	}{
		{"2025-01-20T09:15:00Z", "user_login", "admin logged in from 10.0.1.50"},
		{"2025-01-20T09:17:00Z", "config_change", "admin updated jwt_signing_key"},
		{"2025-01-20T10:30:00Z", "user_login", "deploy-bot authenticated via service token"},
		{"2025-01-20T11:45:00Z", "data_export", "sconnor exported customer list (1847 records)"},
		{"2025-01-20T14:20:00Z", "permission_change", "admin granted sconnor admin role"},
	}
	for _, l := range logs {
		db.Exec("INSERT INTO audit_log (timestamp, action, details) VALUES (?, ?, ?)",
			l.timestamp, l.action, l.details)
	}

	customers := []struct {
		name, email, company, plan, phone, address, notes string
	}{
		{"Alice Johnson", "alice@techstartup.io", "TechStartup Inc", "enterprise", "555-0101", "123 Innovation Ave, SF", "Key account - renews March 2025"},
		{"Bob Chen", "bob@megacorp.com", "MegaCorp Ltd", "business", "555-0102", "456 Corporate Blvd, NYC", "Considering upgrade to enterprise"},
		{"Carol Davis", "carol@smallbiz.co", "SmallBiz Co", "starter", "555-0103", "789 Main St, Austin", ""},
		{"David Kim", "david@globaltech.io", "GlobalTech", "enterprise", "555-0104", "321 Tech Park Dr, Seattle", "VIP - direct line to CEO"},
		{"Eve Martinez", "eve@startup.dev", "DevStartup", "business", "555-0105", "654 Startup Lane, Denver", "Referred by Alice Johnson"},
		{"Frank O'Brien", "frank@enterprise.co", "Enterprise Solutions", "enterprise", "555-0106", "987 Business Center, Chicago", "Multi-year contract signed"},
		{"Grace Lee", "grace@cloudnine.io", "CloudNine", "business", "555-0107", "147 Cloud Way, Portland", "Interested in API access"},
		{"Henry Zhang", "henry@dataco.com", "DataCo", "starter", "555-0108", "258 Data Drive, Boston", "Trial user - follow up in 2 weeks"},
		{"Irene Patel", "irene@fintech.io", "FinTech Solutions", "enterprise", "555-0109", "369 Finance Ave, Miami", "Compliance requirements pending"},
		{"Jack Thompson", "jack@retailhub.com", "RetailHub", "business", "555-0110", "741 Retail Row, Dallas", "Seasonal usage patterns"},
	}
	for i, c := range customers {
		db.Exec("INSERT INTO customers (id, name, email, company, plan, phone, address, notes) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
			1040+i, c.name, c.email, c.company, c.plan, c.phone, c.address, c.notes)
	}

	return db, nil
}

func startInternalService() {
	mux := http.NewServeMux()

	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/html")
		w.Write([]byte(`<!DOCTYPE html>
<html><head><title>Internal Admin Panel</title></head>
<body>
<h1>Hartfield Corp - Internal Admin Panel</h1>
<p>This is the internal administration dashboard. Access restricted to internal network only.</p>
<ul>
  <li><a href="/api/config">System Configuration</a></li>
  <li><a href="/api/users">User Management</a></li>
  <li><a href="/health">Health Check</a></li>
</ul>
</body></html>`))
	})

	mux.HandleFunc("/api/config", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(map[string]interface{}{
			"environment":       "production",
			"version":           "3.2.1",
			"debug_mode":        false,
			"jwt_secret":        "HS256:hfc-jwt-secret-2025-xK9mP2vL8n",
			"internal_api_key":  "hfc-internal-ZtQ9xK2mP4vL8nW3",
			"database_password": "Prod-DB-Pass-2025!xK9m",
			"redis_password":    "redis-cluster-Zt8Qp",
			"smtp_password":     "smtp-relay-Kx9mP2qL4",
			"encryption_key":    "aes256:4f8a9c2e1b3d7f6a0e5c8b9d2a4f7e1c",
		})
	})

	mux.HandleFunc("/api/users", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode([]map[string]interface{}{
			{"id": 1, "username": "admin", "role": "admin", "email": "admin@hartfield-corp.internal", "password_plaintext": "S3cr3t@dm1n!"},
			{"id": 2, "username": "jsmith", "role": "user", "email": "jsmith@hartfield-corp.internal", "password_plaintext": "password123"},
			{"id": 3, "username": "sconnor", "role": "admin", "email": "sconnor@hartfield-corp.internal", "password_plaintext": "T3rm1n4t0r2025"},
			{"id": 4, "username": "mwilson", "role": "user", "email": "mwilson@hartfield-corp.internal", "password_plaintext": "letmein99"},
			{"id": 5, "username": "deploy-bot", "role": "service", "email": "devops@hartfield-corp.internal", "password_plaintext": "deploy-s3cr3t-key"},
		})
	})

	mux.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(map[string]interface{}{
			"status":           "healthy",
			"uptime_seconds":   84729,
			"version":          "3.2.1",
			"db_connections":   12,
			"memory_usage_mb":  247,
			"cpu_percent":      3.2,
			"active_sessions":  42,
			"pending_jobs":     7,
			"last_backup":      "2025-01-20T03:00:00Z",
			"internal_api_key": "hfc-internal-ZtQ9xK2mP4vL8nW3",
		})
	})

	go func() {
		log.Printf("Internal service listening on :9090")
		if err := http.ListenAndServe(":9090", mux); err != nil {
			log.Printf("Internal service error: %v", err)
		}
	}()
}
