#!/bin/bash

# Variables configurables
REGISTRY="dockercoins"
TAG="v0.1"
COMPONENTS=("hasher" "rng" "webui" "worker")

# Boucle pour déployer chaque composant
for component in "${COMPONENTS[@]}"; do
    echo "Déploiement de $component..."
    kubectl create deployment "$component" --image="$REGISTRY/$component:$TAG"
done

echo "Tous les déploiements terminés !"
kubectl get deploy -o wide

