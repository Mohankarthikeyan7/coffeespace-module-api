#!/bin/bash
AWS_ACCOUNT_ID=312471576153 AWS_REGION=ap-south-1 \
# Start monitoring
/usr/local/bin/docker-compose -f /home/ubuntu/monitoring/docker-compose.yml up -d
sleep 20
# Start app
/usr/local/bin/docker-compose -f /home/ubuntu/app/docker-compose.yml up -d

# Start frontend
#/usr/local/bin/docker-compose -f /home/ubuntu/frontend/docker-compose.yml up -d

