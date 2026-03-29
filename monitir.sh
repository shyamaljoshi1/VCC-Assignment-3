#!/bin/bash

# Log file to store system monitoring events
LOG_FILE="/var/log/resource_monitor.log"

# Temporary marker file to track VM creation status
STATUS_MARKER="/tmp/vm_status.flag"

# Generate a unique VM name using a timestamp
NEW_VM="autoscale-vm-$(date +%s)"

# Define the deployment region
DEPLOY_ZONE="asia-south2-a"

# Infinite loop to continuously monitor system performance
while true; do

    # Capture current CPU utilization
    CPU_LOAD=$(top -bn1 | awk '/Cpu/ {print 100 - $8}')

    # Fetch memory consumption percentage
    MEM_USAGE=$(free | awk '/Mem:/ {printf "%.2f", $3/$2 * 100}')

    # Append status details to the log file
    echo "$(date) - CPU: $CPU_LOAD% | Memory: $MEM_USAGE%" >> "$LOG_FILE"

    # If CPU crosses 75% and no VM exists, trigger scaling up
    if (( $(echo "$CPU_LOAD > 75" | bc -l) )) && [ ! -f "$STATUS_MARKER" ]; then
        echo "$(date) - High CPU detected! Launching additional VM..." >> "$LOG_FILE"

        # Deploy a new virtual machine
        /home/local_vm/gcp/google-cloud-sdk/bin/gcloud compute instances create "$NEW_VM" \
        --zone="$DEPLOY_ZONE" \
        --machine-type=n1-standard-1 >> "$LOG_FILE" 2>&1 && sleep 20

        echo "$(date) - VM ($NEW_VM) is now running." >> "$LOG_FILE"

        # Mark VM creation to prevent duplicates
        echo "$NEW_VM" > "$STATUS_MARKER"
    fi

    # If CPU drops below 50%, remove extra VM
    if (( $(echo "$CPU_LOAD < 50" | bc -l) )) && [ -f "$STATUS_MARKER" ]; then
        EXISTING_VM=$(cat "$STATUS_MARKER")
        echo "$(date) - Low CPU detected! Shutting down ($EXISTING_VM)..." >> "$LOG_FILE"

        # Remove the virtual machine
        /home/local_vm/gcp/google-cloud-sdk/bin/gcloud compute instances delete "$EXISTING_VM" \
        --zone="$DEPLOY_ZONE" -q >> "$LOG_FILE" 2>&1

        echo "$(date) - VM ($EXISTING_VM) successfully terminated." >> "$LOG_FILE"

        # Clear the marker file
        rm -f "$STATUS_MARKER"
    fi

    # Wait 10 seconds before the next check
    sleep 10
done
