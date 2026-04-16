#!/bin/bash
set -e

# Update system packages
apt-get update
apt-get upgrade -y

# Install nginx
apt-get install -y nginx

# Create custom response page for Server 1
cat > /var/www/html/index.html <<'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>TechX Load Balancing Demo</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
            margin: 0;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
        }
        .container {
            text-align: center;
            background: white;
            padding: 40px;
            border-radius: 10px;
            box-shadow: 0 4px 6px rgba(0,0,0,0.1);
        }
        h1 { color: #333; margin: 0 0 20px 0; }
        .server-id { font-size: 48px; font-weight: bold; color: #667eea; margin: 20px 0; }
        .timestamp { color: #666; font-size: 14px; margin: 10px 0; }
        .hostname { color: #999; font-size: 12px; margin: 10px 0; font-family: monospace; }
    </style>
</head>
<body>
    <div class="container">
        <h1>TechX Load Balancing Demo</h1>
        <div class="server-id">Server 1</div>
        <p>This request was served by <strong>EC2 Instance 1</strong></p>
        <div class="timestamp">Timestamp: <span id="timestamp"></span></div>
        <div class="hostname">Hostname: <span id="hostname"></span></div>
    </div>
    <script>
        document.getElementById('timestamp').textContent = new Date().toISOString();
        fetch('/server-info')
            .then(r => r.text())
            .then(hostname => document.getElementById('hostname').textContent = hostname)
            .catch(() => document.getElementById('hostname').textContent = 'unknown');
    </script>
</body>
</html>
EOF

# Create server-info endpoint (returns hostname)
cat > /var/www/html/server-info <<'EOF'
i-server-1-placeholder
EOF

# Create health check endpoint
cat > /var/www/html/health <<'EOF'
{"status": "healthy"}
EOF

# Configure nginx to serve the health check with proper content type
cat > /etc/nginx/sites-available/default <<'EOF'
server {
    listen 80 default_server;
    listen [::]:80 default_server;

    server_name _;

    root /var/www/html;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    location /health {
        access_log off;
        return 200 "OK";
        add_header Content-Type text/plain;
    }

    location /server-info {
        access_log off;
        return 200 "Server 1";
        add_header Content-Type text/plain;
    }
}
EOF

# Test nginx configuration
nginx -t

# Start and enable nginx
systemctl start nginx
systemctl enable nginx

echo "Server 1 setup complete!"
