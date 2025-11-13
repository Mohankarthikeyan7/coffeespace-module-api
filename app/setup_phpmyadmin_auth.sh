#!/bin/bash

# Create phpmyadmin directory if it doesn't exist
mkdir -p phpmyadmin

# Create .htpasswd file with username: dev, password: Pounds
# Using htpasswd command (install with: sudo apt-get install apache2-utils)
htpasswd -cb phpmyadmin/.htpasswd dev Pounds

echo "Authentication file created successfully!"
echo "Username: dev"
echo "Password: Pounds"
echo ""
echo "Now run: docker compose up -d"
