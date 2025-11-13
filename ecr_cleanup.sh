#!/bin/bash
set -euo pipefail

AWS_REGION="ap-south-1"
REPOS=("coffeespace-frontend" "coffeespace-backend")
KEEP_COUNT=3

for REPO_NAME in "${REPOS[@]}"; do
    echo "Cleaning up repository: $REPO_NAME"

    # Check if repository exists
    if ! aws ecr describe-repositories --repository-names "$REPO_NAME" --region "$AWS_REGION" >/dev/null 2>&1; then
        echo "Repository $REPO_NAME does not exist, skipping..."
        continue
    fi

    # Get list of image details sorted by pushedAt (oldest first)
    # We want to delete the oldest images and keep the newest ones
    IMAGES_JSON=$(aws ecr describe-images \
        --repository-name "$REPO_NAME" \
        --region "$AWS_REGION" \
        --query 'sort_by(imageDetails,&imagePushedAt)' \
        --output json)

    # Count total images
    TOTAL=$(echo "$IMAGES_JSON" | jq '. | length')
    
    echo "Repository $REPO_NAME has $TOTAL images"

    if [ "$TOTAL" -gt "$KEEP_COUNT" ]; then
        # Calculate how many images to delete
        DELETE_COUNT=$((TOTAL - KEEP_COUNT))
        echo "Will delete $DELETE_COUNT oldest images, keeping $KEEP_COUNT newest"

        # Get the oldest images to delete (first DELETE_COUNT images in the sorted array)
        DELETE_IMAGES=$(echo "$IMAGES_JSON" | jq -r ".[0:$DELETE_COUNT][] | .imageDigest")

        for digest in $DELETE_IMAGES; do
            echo "Deleting old image: $digest from $REPO_NAME"
            
            # Delete the image and capture the result
            if RESULT=$(aws ecr batch-delete-image \
                --repository-name "$REPO_NAME" \
                --region "$AWS_REGION" \
                --image-ids imageDigest="$digest" 2>&1); then
                echo "$RESULT"
            else
                echo "Failed to delete $digest: $RESULT"
            fi
        done
    else
        echo "Repository $REPO_NAME has $TOTAL images (≤ $KEEP_COUNT), nothing to delete."
    fi
    
    echo ""  # Add blank line between repositories
done

echo "ECR cleanup completed!"
