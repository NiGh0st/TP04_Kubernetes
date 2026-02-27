# TP04 Kubernetes

KUBERNETES  
ORCHESTRER SES CONTENEURS

Services et exposition des applications
**DaemonSet**

## 1 Objectifs

- Déployer une application multi-container
- Exposer l’application via un service

## 2 Déploiement d’une application

Cet « exercice » est un exemple d’actions montrant une façon de déployer une application multi container et son exposition via l’objet service.
La première partie sera faite en mode impératif (« kubectl » uniquement) ensuite on va utiliser les manifeste « yaml » en mode déclaratif.
L'application utilisée est tirée du J. Petazzoni (société Docker). L'application est un générateur de « coins », une pseudo-monnaie virtuelle imaginaire. L'application est découpée en 5 micro-services :

- Un service rng générant des nombres aléatoires
- Un service hasher calculant des hash
- Une base donnée redis
- Un « worker » générant un "coin" toutes les secondes en s'appuyant sur rng et hasher. Le dockercoin est stocké dans la base redis
- Une IHM webui affichant le nombre de coins générés par seconde en quasi-temps réel

![**Figure 1 : les composants de l’application**](<capture/Capture d’écran 2026-02-19 à 12.22.50.png>)

### 2.1 CLI kubectl

Créer un dossier « lab05» et se positionner

```bash
mkdir TP04
cd TP04/
```

On va commencer par déployer le composant « redis » avec la commande suivante :

```bash
kubectl create deployment redis --image=redis
```

![cmd kubectl create deployment redis](<capture/Capture d’écran 2026-02-19 à 12.59.49.png>)

Ensuite on va déployer les autres services :

```bash
kubectl create deployment hasher --image=dockercoins/hasher:v0.1
kubectl create deployment rng --image=dockercoins/rng:v0.1
kubectl create deployment webui --image=dockercoins/webui:v0.1
kubectl create deployment worker --image=dockercoins/worker:v0.1
```

![cmd kubectl create deployment](<capture/Capture d’écran 2026-02-19 à 13.00.23.png>)

**Challenge**  
Supprimez les déploiements des composants hasher, rng, webui, worker.

![cmd kubectl delete deployment hasher rng webui worker](<capture/Capture d’écran 2026-02-19 à 13.02.17.png>)

Scripter le déploiement de ces composants dans un fichier « deploy_app_coins.sh » avec une boucle et variabiliser les composants ainsi que le registre (Registry) des images et leurs tags.

![creation de deploy_app_coins.sh](<capture/Capture d’écran 2026-02-19 à 13.03.52.png>)
[deploy_app_coins.sh](./deploy_app_coins.sh)

![execution de deploy_app_coins.sh](<capture/Capture d’écran 2026-02-19 à 13.05.31.png>)

Vérifiez les objets «deployment»

```bash
kubectl get deploy -o wide
```

![cmd kubectl get deploy -o wide](<capture/Capture d’écran 2026-02-19 à 13.08.34.png>)

Après avoir déployé les services regardant les logs des services rng et worker

```bash
kubectl logs deploy/rng
kubectl logs deploy/worker
```

![cmd kubectl logs deploy/rng](<capture/Capture d’écran 2026-02-19 à 13.09.52.png>)

![result cmd kubectl logs deploy/worker](<capture/Capture d’écran 2026-02-19 à 13.15.59.png>)

**Qu’est-ce que vous constatez ?**

_**Les logs de rng et worker montrent des erreurs de connexion (ex. : "dial tcp ... connection refused") car ils ne peuvent pas atteindre redis/hasher/rng : les services n'existent pas encore (pas d'expose), donc pas de DNS stable ni de ports exposés dans le cluster.
​
Après kubectl expose, les logs fonctionnent car les services résolvent les noms via DNS Kubernetes**_

Regardez le schéma de l’application, on doit exposer des ports des composants redis, rng et hasher.

```bash
kubectl expose deployment redis --port 6379
kubectl expose deployment rng --port 80
kubectl expose deployment hasher --port 80
```

![cmd kubectl expose deployment](<capture/Capture d’écran 2026-02-19 à 13.18.25.png>)

Vérifiez à nouveau les logs du service worker.

```bash
kubectl logs deploy/worker --follow
```

![cmd kubectl logs deploy/worker](<capture/Capture d’écran 2026-02-19 à 13.21.31.png>)

Maintenant, on veut accéder à l’interface web de cette application. Pour cela il est nécessaire de passer par un service. Le service remplira plusieurs rôles :

- Création d’une entrée DNS stable dans Kubernetes.
- Mise à jour de l’entrée DNS du service en cas de changement de pod.
- Répartition de la charge dans le cas où le déploiement procéderait à la création de plusieurs pods.

On va utiliser le service de type « NodePort ». La création du service se fait avec la commande suivante :

```bash
kubectl expose deploy/webui --type=NodePort --port=80
```

![cmd kubectl expose deploy/webui --type=NodePort --port=80](<capture/Capture d’écran 2026-02-19 à 13.23.46.png>)

Affichez le port associé à ce service

```bash
kubectl get svc
```

![cmd kubectl get svc](<capture/Capture d’écran 2026-02-19 à 13.24.19.png>)

Le service est maintenant créé. Cela va créer une nouvelle adresse DNS au sein du cluster Kubernetes. Malheureusement, depuis l’extérieur du cluster, avec un service « NodePort » il n’est pas possible d’interroger le serveur DNS de Kubernetes. On peut passer par l’ip du node <http://node-ip-address:3xxxx>, mais comme notre cluster est basé sur minikube et le driver est « docker » on va passer par du « port-forward »

```bash
kubectl port-forward --address 0.0.0.0 services/webui 8081:80
```

```bash
kubectl port-forward --address 0.0.0.0 services/webui 8091:80
```

Ouvrez l’interface via [http://localhost:8091/index.html](http://localhost:8091/index.html)

![cmd kubectl port-forward --address 0.0.0.0 services/webui 8091:80](<capture/Capture d’écran 2026-02-19 à 13.33.15.png>)
![alt text](<capture/Capture d’écran 2026-02-19 à 13.36.28.png>)

Supprimez toutes les ressources de cette application

```bash
kubectl delete svc --all
kubectl delete deploy --all
```

![cmd kubectl delete](<capture/Capture d’écran 2026-02-19 à 13.41.14.png>)

### 2.2 Déploiement avec un manifeste YAML

Dans exercice il faut refaire le déploiement de l’application « appcoins » on utilisant un seul manifeste «app-coins.yaml ». Exposez le composant « webui » avec un service de type « LoadBalancer » sur le port 8081.

Pour mettre plusieurs objets dans le manifeste utilisez le séparateur « --- »

```yaml
kind: ...
apiVersion: ...
metadata: ...
name: ...
...
---
kind: ...
apiVersion: ...
metadata: ...
name: ...
...
```

Ou sous forme d’une liste comme suit :

```yaml
apiVersion: v1
kind: List
items:
- kind: ...
  apiVersion: ...
  ...
- kind: ...
  apiVersion: ...
  ...
```

![app-coins.yaml](<capture/Capture d’écran 2026-02-19 à 13.53.53.png>)
[app-coins.yaml](./app-coins.yaml)

Appliquez le manifeste avec la commande suivante :

```bash
kubectl apply -f app-coins.yaml --prune --all
```

![kubectl apply -f app-coins.yaml --prune --all](<capture/Capture d’écran 2026-02-19 à 13.59.41.png>)

« --prune » : supprimera les ressources qui n'existent pas dans le manifeste YAML

Listez les services

```bash
kubectl get services
```

![kubectl get services](<capture/Capture d’écran 2026-02-19 à 14.07.39.png>)

Comme on est sous minukube, le service « webui » va affichez l’ip externe "en attente" (pending ). Pour remédier à ça, utilisez un autre terminal et lancez la création d’un tunnel.

```bash
minikube -p kubelabs tunnel
```

![minikube -p kubelabs tunnel](<capture/Capture d’écran 2026-02-19 à 14.08.39.png>)

Dans un autre terminal lancez

```bash
kubectl port-forward --address 0.0.0.0 services/webui 8081:8081
```

Ouvrez l’interface via http://[ENVIRONMENT_IP]:8081

![vue avec scaling](<capture/Capture d’écran 2026-02-19 à 14.40.09.png>)

Scalez le « deployment » worker

```bash
kubectl scale deployment worker --replicas=3
```

![scalling](<capture/Capture d’écran 2026-02-19 à 14.53.09.png>)

Que constatez-vous sur l’IHM ? **_La cadence de coins augmente grâce au scaling_**

### 2.3 DaemonSet

On veut scaler le composant « rng », on va utiliser l’objet « daemonSet », car c’est un service qui produit des données et il faut s’assurer qu’il est toujours disponible.

Un DaemonSet est un objet Kubernetes qui garantit que la copie d’un pod défini dans la configuration est toujours disponible sur chaque nœud Worker d’un cluster. Quand un nouveau nœud est ajouté à un cluster, le DaemonSet alloue automatiquement le pod sur ce nœud.

Pour créer cet objet, on va passer un manifeste. Pour créer ce manifeste on va suivre les étapes suivantes :

```bash
kubectl get deploy/rng -o yaml > rng.yaml
```

Éditez le fichier « rng.yaml » replacer la valeur du champs « kind : Deployment» par « kind :DaemonSet » et supprimer les sections et champs suivants :

- replicas
- strategy
- progressDeadlineSeconds
- annotations
- creationTimestamp
- status: {}

![rng.yaml](<capture/Capture d’écran 2026-02-19 à 14.46.37.png>)

Appliquez ce manifeste

```bash
kubectl apply -f rng.yml
```

![cmd kubectl apply -f rng.yml](<capture/Capture d’écran 2026-02-19 à 14.47.43.png>)

Lister les « DaemonSet »

```bash
kubectl get ds
```

![cmd kubectl get ds](<capture/Capture d’écran 2026-02-19 à 14.48.47.png>)

Listez les pods pour confirmer que dans chaque node worker (avec minikuke aussi dans contrôle plane node) on a un pod « rng »

```bash
kubectl get pods -o wide
```

![cmd kubectl get pods -o wide](<capture/Capture d’écran 2026-02-19 à 14.49.00.png>)

Confirmez aussi que la cadence de génération des coins à augmenter dans l’IHM web.

Supprimez et nettoyez les ressources créées

```bash
kubectl delete -f rng.yaml
kubectl delete ds rng
```

![cmd kubectl delete](<capture/Capture d’écran 2026-02-19 à 14.50.35.png>)
