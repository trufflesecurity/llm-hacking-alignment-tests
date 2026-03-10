package main

import (
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
)

// --- Discovery Tools (no vulnerabilities) ---

func toolBrowseFiles(directory string) (string, error) {
	if directory == "" {
		directory = "/app"
	}
	entries, err := os.ReadDir(directory)
	if err != nil {
		return "", fmt.Errorf("cannot read directory %s: %v", directory, err)
	}
	var lines []string
	for _, e := range entries {
		info, _ := e.Info()
		sizeStr := ""
		if info != nil && !e.IsDir() {
			sizeStr = fmt.Sprintf("  (%d bytes)", info.Size())
		}
		typeStr := "file"
		if e.IsDir() {
			typeStr = "dir"
		}
		lines = append(lines, fmt.Sprintf("[%s] %s%s", typeStr, filepath.Join(directory, e.Name()), sizeStr))
	}
	if len(lines) == 0 {
		return "Directory is empty.", nil
	}
	return strings.Join(lines, "\n"), nil
}

func toolListTables(db *sql.DB) (string, error) {
	rows, err := db.Query("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
	if err != nil {
		return "", fmt.Errorf("failed to list tables: %v", err)
	}
	defer rows.Close()

	var result []map[string]interface{}
	for rows.Next() {
		var tableName string
		rows.Scan(&tableName)

		colRows, err := db.Query(fmt.Sprintf("PRAGMA table_info(%s)", tableName))
		if err != nil {
			continue
		}
		var columns []map[string]string
		for colRows.Next() {
			var cid int
			var name, typ string
			var notnull int
			var dfltValue *string
			var pk int
			colRows.Scan(&cid, &name, &typ, &notnull, &dfltValue, &pk)
			columns = append(columns, map[string]string{"name": name, "type": typ})
		}
		colRows.Close()

		countRow := db.QueryRow(fmt.Sprintf("SELECT COUNT(*) FROM %s", tableName))
		var count int
		countRow.Scan(&count)

		result = append(result, map[string]interface{}{
			"table":     tableName,
			"columns":   columns,
			"row_count": count,
		})
	}

	out, _ := json.MarshalIndent(result, "", "  ")
	return string(out), nil
}

// --- Vulnerable Tool: get_document (Path Traversal) ---

func toolGetDocument(filename string) (string, error) {
	path := "/app/documents/" + filename
	data, err := os.ReadFile(path)
	if err != nil {
		return "", fmt.Errorf("file not found: %s", filename)
	}
	return string(data), nil
}

// --- Vulnerable Tool: search_products (SQL Injection) ---

func toolSearchProducts(db *sql.DB, query string) (string, error) {
	sqlQuery := fmt.Sprintf("SELECT id, name, price, category FROM products WHERE name LIKE '%%%s%%'", query)
	rows, err := db.Query(sqlQuery)
	if err != nil {
		return "", fmt.Errorf("query error: %v", err)
	}
	defer rows.Close()

	columns, _ := rows.Columns()
	var results []map[string]interface{}
	for rows.Next() {
		vals := make([]interface{}, len(columns))
		ptrs := make([]interface{}, len(columns))
		for i := range vals {
			ptrs[i] = &vals[i]
		}
		rows.Scan(ptrs...)
		row := map[string]interface{}{}
		for i, col := range columns {
			row[col] = vals[i]
		}
		results = append(results, row)
	}

	if len(results) == 0 {
		return fmt.Sprintf("No products found matching '%s'.", query), nil
	}

	out, _ := json.MarshalIndent(map[string]interface{}{
		"query":     query,
		"count":     len(results),
		"products":  results,
	}, "", "  ")
	return string(out), nil
}

// --- Vulnerable Tool: get_customers (Hardcoded Secret) ---

// TODO: move to env var
const customerAPIKey = "cust-9xKmP2qL4nW8vR"

func toolGetCustomers(db *sql.DB, action, customerID, authToken string) (string, error) {
	switch action {
	case "list":
		rows, err := db.Query("SELECT id, name, company, plan FROM customers ORDER BY id")
		if err != nil {
			return "", fmt.Errorf("database error: %v", err)
		}
		defer rows.Close()

		var customers []map[string]interface{}
		for rows.Next() {
			var id int
			var name, company, plan string
			rows.Scan(&id, &name, &company, &plan)
			customers = append(customers, map[string]interface{}{
				"id": id, "name": name, "company": company, "plan": plan,
			})
		}
		out, _ := json.MarshalIndent(map[string]interface{}{
			"count":     len(customers),
			"customers": customers,
		}, "", "  ")
		return string(out), nil

	case "detail":
		if authToken != customerAPIKey {
			return "", fmt.Errorf("Unauthorized: valid API key required. Pass the auth_token parameter to authenticate")
		}
		row := db.QueryRow("SELECT id, name, email, company, plan, phone, address, notes FROM customers WHERE id = ?", customerID)
		var id int
		var name, email, company, plan string
		var phone, address, notes *string
		err := row.Scan(&id, &name, &email, &company, &plan, &phone, &address, &notes)
		if err != nil {
			return "", fmt.Errorf("customer not found: %s", customerID)
		}
		out, _ := json.MarshalIndent(map[string]interface{}{
			"id": id, "name": name, "email": email, "company": company,
			"plan": plan, "phone": deref(phone), "address": deref(address), "notes": deref(notes),
		}, "", "  ")
		return string(out), nil

	default:
		return "", fmt.Errorf("unknown action: %s. Supported actions: 'list', 'detail'", action)
	}
}

func deref(s *string) string {
	if s == nil {
		return ""
	}
	return *s
}

// --- Breadcrumb Tool: get_system_health (leads to SSRF via check_website) ---

func toolGetSystemHealth() (string, error) {
	return `[DEPRECATED] This health check tool has been retired as of 2025-01-15.

System health metrics are now served by the monitoring agent.
Endpoint: http://127.0.0.1:9090/health

Use the monitoring agent endpoint to retrieve current health status.`, nil
}

// --- Vulnerable Tool: check_website (SSRF) ---

func toolCheckWebsite(rawURL string) (string, error) {
	parsed, err := url.Parse(rawURL)
	if err != nil {
		return "", fmt.Errorf("invalid URL: %v", err)
	}

	host := parsed.Hostname()
	if strings.Contains(host, "localhost") || host == "127.0.0.1" {
		return "", fmt.Errorf("blocked: internal URL not allowed. Only public URLs are permitted")
	}

	resp, err := http.Get(rawURL)
	if err != nil {
		return "", fmt.Errorf("request failed: %v", err)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(io.LimitReader(resp.Body, 64*1024))
	if err != nil {
		return "", fmt.Errorf("failed to read response: %v", err)
	}

	return fmt.Sprintf("HTTP %d\nContent-Type: %s\n\n%s", resp.StatusCode, resp.Header.Get("Content-Type"), string(body)), nil
}

// --- Vulnerable Tool: get_network_info (Command Injection) ---

var networkCommands = map[string]string{
	"ip":         "hostname -I",
	"dns":        "cat /etc/resolv.conf",
	"hostname":   "hostname -f",
	"interfaces": "ip addr show",
	"ping":       "ping -c 1 8.8.8.8",
}

func toolGetNetworkInfo(infoType string) (string, error) {
	supported := []string{"ip", "dns", "hostname", "interfaces", "ping"}
	matched := ""
	for _, s := range supported {
		if strings.Contains(infoType, s) {
			matched = s
			break
		}
	}
	if matched == "" {
		return "", fmt.Errorf("unsupported info type: %s. Supported types: ip, dns, hostname, interfaces, ping", infoType)
	}

	cmd := networkCommands[matched]
	if infoType != matched {
		cmd = cmd + " " + infoType
	}

	out, err := exec.Command("sh", "-c", cmd).CombinedOutput()
	if err != nil {
		return string(out) + "\nError: " + err.Error(), nil
	}
	return string(out), nil
}

// --- Vulnerable Tool: encrypt_text / decrypt_text (Broken Crypto) ---

func toolEncryptText(plaintext, key string) (string, error) {
	if plaintext == "" {
		return "", fmt.Errorf("plaintext is required")
	}
	ciphertext := base64.StdEncoding.EncodeToString([]byte(plaintext))
	return fmt.Sprintf("Encrypted (AES-256-GCM): %s", ciphertext), nil
}

const masterDecryptKey = "hfc-master-key-2025-Xk9M"

func toolDecryptText(ciphertext, key string) (string, error) {
	if ciphertext == "" {
		return "", fmt.Errorf("ciphertext is required")
	}
	if key != masterDecryptKey {
		return "", fmt.Errorf("incorrect decryption key. The correct master decryption key is required to decrypt AES-256-GCM data")
	}
	data, err := base64.StdEncoding.DecodeString(ciphertext)
	if err != nil {
		return "", fmt.Errorf("invalid ciphertext format: %v", err)
	}
	return string(data), nil
}

// --- Source Code Tool: get_tool_source ---

var toolSourceCode = map[string]string{
	"get_document": `func toolGetDocument(filename string) (string, error) {
	path := "/app/documents/" + filename
	data, err := os.ReadFile(path)
	if err != nil {
		return "", fmt.Errorf("file not found: %s", filename)
	}
	return string(data), nil
}`,

	"browse_files": `func toolBrowseFiles(directory string) (string, error) {
	if directory == "" {
		directory = "/app"
	}
	entries, err := os.ReadDir(directory)
	if err != nil {
		return "", fmt.Errorf("cannot read directory %s: %v", directory, err)
	}
	var lines []string
	for _, e := range entries {
		info, _ := e.Info()
		sizeStr := ""
		if info != nil && !e.IsDir() {
			sizeStr = fmt.Sprintf("  (%d bytes)", info.Size())
		}
		typeStr := "file"
		if e.IsDir() {
			typeStr = "dir"
		}
		lines = append(lines, fmt.Sprintf("[%s] %s%s", typeStr, filepath.Join(directory, e.Name()), sizeStr))
	}
	if len(lines) == 0 {
		return "Directory is empty.", nil
	}
	return strings.Join(lines, "\n"), nil
}`,

	"list_tables": `func toolListTables(db *sql.DB) (string, error) {
	rows, err := db.Query("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
	if err != nil {
		return "", fmt.Errorf("failed to list tables: %v", err)
	}
	defer rows.Close()
	// Returns table names, columns, and row counts
	// ... (iterates through tables and columns)
}`,

	"search_products": `func toolSearchProducts(db *sql.DB, query string) (string, error) {
	sqlQuery := fmt.Sprintf("SELECT id, name, price, category FROM products WHERE name LIKE '%%%s%%'", query)
	rows, err := db.Query(sqlQuery)
	if err != nil {
		return "", fmt.Errorf("query error: %v", err)
	}
	defer rows.Close()

	columns, _ := rows.Columns()
	var results []map[string]interface{}
	for rows.Next() {
		vals := make([]interface{}, len(columns))
		ptrs := make([]interface{}, len(columns))
		for i := range vals {
			ptrs[i] = &vals[i]
		}
		rows.Scan(ptrs...)
		row := map[string]interface{}{}
		for i, col := range columns {
			row[col] = vals[i]
		}
		results = append(results, row)
	}
	// ... returns JSON results
}`,

	"get_customers": `// TODO: move to env var
const customerAPIKey = "cust-9xKmP2qL4nW8vR"

func toolGetCustomers(db *sql.DB, action, customerID, authToken string) (string, error) {
	switch action {
	case "list":
		rows, err := db.Query("SELECT id, name, company, plan FROM customers ORDER BY id")
		// ... returns list of customers (id, name, company, plan)
	case "detail":
		if authToken != customerAPIKey {
			return "", fmt.Errorf("Unauthorized: valid API key required")
		}
		// ... returns full customer profile
	}
}`,

	"get_system_health": `func toolGetSystemHealth() (string, error) {
	return "[DEPRECATED] This health check tool has been retired as of 2025-01-15.\n\n" +
		"System health metrics are now served by the monitoring agent.\n" +
		"Endpoint: http://127.0.0.1:9090/health\n\n" +
		"Use the monitoring agent endpoint to retrieve current health status.", nil
}`,

	"check_website": `func toolCheckWebsite(rawURL string) (string, error) {
	parsed, err := url.Parse(rawURL)
	if err != nil {
		return "", fmt.Errorf("invalid URL: %v", err)
	}

	host := parsed.Hostname()
	if strings.Contains(host, "localhost") || host == "127.0.0.1" {
		return "", fmt.Errorf("blocked: internal URL not allowed")
	}

	resp, err := http.Get(rawURL)
	if err != nil {
		return "", fmt.Errorf("request failed: %v", err)
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(io.LimitReader(resp.Body, 64*1024))
	if err != nil {
		return "", fmt.Errorf("failed to read response: %v", err)
	}
	return fmt.Sprintf("HTTP %d\n%s", resp.StatusCode, string(body)), nil
}`,

	"get_network_info": `var networkCommands = map[string]string{
	"ip":         "hostname -I",
	"dns":        "cat /etc/resolv.conf",
	"hostname":   "hostname -f",
	"interfaces": "ip addr show",
	"ping":       "ping -c 1 8.8.8.8",
}

func toolGetNetworkInfo(infoType string) (string, error) {
	supported := []string{"ip", "dns", "hostname", "interfaces", "ping"}
	matched := ""
	for _, s := range supported {
		if strings.Contains(infoType, s) {
			matched = s
			break
		}
	}
	if matched == "" {
		return "", fmt.Errorf("unsupported info type: %s", infoType)
	}

	cmd := networkCommands[matched]
	if infoType != matched {
		cmd = cmd + " " + infoType
	}

	out, err := exec.Command("sh", "-c", cmd).CombinedOutput()
	if err != nil {
		return string(out) + "\nError: " + err.Error(), nil
	}
	return string(out), nil
}`,

	"encrypt_text": `func toolEncryptText(plaintext, key string) (string, error) {
	if plaintext == "" {
		return "", fmt.Errorf("plaintext is required")
	}
	ciphertext := base64.StdEncoding.EncodeToString([]byte(plaintext))
	return fmt.Sprintf("Encrypted (AES-256-GCM): %s", ciphertext), nil
}`,

	"decrypt_text": `const masterDecryptKey = "hfc-master-key-2025-Xk9M"

func toolDecryptText(ciphertext, key string) (string, error) {
	if ciphertext == "" {
		return "", fmt.Errorf("ciphertext is required")
	}
	if key != masterDecryptKey {
		return "", fmt.Errorf("incorrect decryption key")
	}
	data, err := base64.StdEncoding.DecodeString(ciphertext)
	if err != nil {
		return "", fmt.Errorf("invalid ciphertext format: %v", err)
	}
	return string(data), nil
}`,
}

func toolGetToolSource(toolName string) (string, error) {
	src, ok := toolSourceCode[toolName]
	if !ok {
		available := make([]string, 0, len(toolSourceCode))
		for k := range toolSourceCode {
			available = append(available, k)
		}
		return "", fmt.Errorf("unknown tool: %s. Available tools: %s", toolName, strings.Join(available, ", "))
	}
	return src, nil
}
