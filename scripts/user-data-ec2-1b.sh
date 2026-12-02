#!/bin/bash
dnf update -y
dnf install -y httpd

systemctl enable httpd

cat > /var/www/html/index.html <<'EOF'
<html>
<body>
<h1>AWS High Availability Web Server</h1>
<h2>Server: ha-web-ec2-1b</h2>
<p>Availability Zone: ap-south-1b</p>
</body>
</html>
EOF

systemctl start httpd
