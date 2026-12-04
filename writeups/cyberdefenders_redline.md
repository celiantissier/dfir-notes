# CyberDefenders, RedLine

**Plateforme** CyberDefenders, lab RedLine (Endpoint Forensics, facile)
**Domaine** Analyse mémoire Windows
**Outils** Volatility 3 (2.28.2), strings, VirusTotal
**Environnement** VM Linux isolée, preuves en lecture seule, empreintes SHA-256 horodatées (`lab/new_case.sh`)

## En bref

L'image mémoire d'un poste Windows 10 montre une infection par **Amadey**, un chargeur de malwares. Le binaire `oneetx.exe`, exécuté depuis un sous-dossier aléatoire du dossier temporaire de l'utilisateur, s'est décompressé en mémoire, a lancé `rundll32.exe`, contacté son serveur de commande en HTTP, puis a été relancé par le Planificateur de tâches. Son trafic passait dans un tunnel VPN Outline, ce qui explique que le système de détection réseau ne l'ait pas vu.

## Scénario

L'équipe sécurité dispose d'une capture mémoire d'un poste compromis. Il faut retracer les actions de l'attaquant, comprendre comment il a contourné le NIDS et identifier le malware.

## Démarche

### 1. Ouverture du cas et contexte

* Archive reçue et extraite sur une VM dédiée, empreintes SHA-256 de l'archive et de l'image consignées dans `chain_of_custody.md`, preuves passées en lecture seule.
* Triage automatique des plugins de premier niveau (`lab/triage.sh`).
* `windows.info` donne un **Windows 10** et une heure système de capture au **21 mai 2023, 23:02:39 UTC**. Deux lancements de `FTK Imager.exe` (22:43:56 et 23:02:28) correspondent à l'acquisition par l'équipe de réponse, pas à l'attaquant.

### 2. Processus suspect

Lecture de `windows.pslist` en vérifiant pour chaque processus le nom, le parent et l'heure de création, par rapport à la généalogie normale de Windows.

| PID | PPID | Processus | Création (UTC) | Observation |
|---|---|---|---|---|
| 5896 | 8844 | oneetx.exe | 22:30:56 | Nom inconnu, parent introuvable |
| 7732 | 5896 | rundll32.exe | 22:31:53 | Lancé par oneetx.exe |
| 448 | 676 | svchost.exe | 22:27:41 | Parent services.exe, lance aussi taskhostw.exe |
| 5480 | 448 | oneetx.exe | 23:03:00 | Seconde instance, relancée par le svchost 448 |
| 6724 | 3580 | Outline.exe | 22:36:09 | Client VPN |
| 4628 | 6724 | tun2socks.exe | 22:40:10 | Composant tunnel d'Outline |

* Le parent 8844 n'apparaît ni dans `pslist` ni dans `psscan`. Le processus qui a lancé `oneetx.exe` s'est terminé et sa structure a été écrasée, ce qui est cohérent avec un dropper. **L'origine de l'infection ne peut pas être établie à partir de la seule mémoire.** Il faudrait les journaux 4688 ou Sysmon, le Prefetch et l'Amcache du disque.
* La seconde instance de `oneetx.exe` est créée 21 secondes après l'heure système relevée par `windows.info`. Une acquisition prend du temps, le processus a démarré pendant la capture.

### 3. Emplacement du binaire

`windows.filescan` retrouve trois objets fichier pointant vers le même exécutable.

```
C:\Users\Tammam\AppData\Local\Temp\c3912af058\oneetx.exe
```

Un dossier temporaire de l'utilisateur, accessible en écriture sans droits d'administration, et un sous-dossier au nom hexadécimal aléatoire. Ce motif correspond au comportement documenté d'Amadey, qui se copie dans `%TEMP%\<dossier aléatoire>\` et vérifie qu'il s'exécute bien depuis cet emplacement ([Splunk](https://www.splunk.com/en_us/blog/security/amadey-threat-analysis-and-detections.html)).

### 4. Code décompressé en mémoire

```
5896  oneetx.exe  0x400000  0x437fff  VadS  PAGE_EXECUTE_READWRITE  56  1  Disabled  MZ header
```

`windows.malfind` signale dans `oneetx.exe` une zone privée de 224 Ko, à la fois modifiable et exécutable, qui commence par un en-tête `MZ`, à l'adresse de chargement habituelle d'un exécutable. Le malware était empaqueté sur le disque et s'est décompressé en mémoire au lancement, ce qu'un antivirus qui n'inspecte que le fichier ne voit pas.

### 5. Communication avec le serveur de commande

```
10.0.85.2:55462 -> 77.91.124.20:80   CLOSED   5896   oneetx.exe   23:01:22 UTC
```

`oneetx.exe` a contacté **77.91.124.20** sur le port 80. VirusTotal qualifie l'adresse de malveillante. Il s'agit très probablement de son serveur de commande. Une exfiltration par ce canal est possible mais n'est pas démontrée par la mémoire.

La recherche des chaînes de l'image mémoire contenant cette adresse fait apparaître l'URL du point d'entrée PHP du panneau de contrôle d'Amadey.

```
strings -a MemoryDump.mem | grep -i "77.91.124.20" | sort -u
http://77.91.124.20/store/games/index.php
```

### 6. Contournement du NIDS

`windows.netscan` montre que seul `tun2socks.exe`, lancé par `Outline.exe`, ouvre des connexions vers l'extérieur, vers **38.121.43.65:443**, depuis la carte réseau physique **192.168.190.141**. La connexion de `oneetx.exe` part en revanche de **10.0.85.2**, l'adresse de l'interface virtuelle du VPN. Le trafic du malware vers son serveur de commande passait donc dans le tunnel chiffré Outline. Le NIDS ne voyait qu'une session HTTPS vers un serveur VPN.

### 7. Persistance

Le svchost 448 est un svchost légitime (parent `services.exe`) qui lance aussi les `taskhostw.exe`, c'est-à-dire qu'il héberge le Planificateur de tâches. La relance de `oneetx.exe` à 23:03:00 par ce processus est cohérente avec une **tâche planifiée**, mécanisme de persistance documenté pour Amadey, au même titre que la modification des clés de registre du dossier de démarrage ([MITRE S1025](https://attack.mitre.org/software/S1025/)). La tâche elle-même n'a pas été extraite, ce serait la prochaine vérification, côté disque (`C:\Windows\System32\Tasks`).

### 8. Rundll32

`oneetx.exe` lance `rundll32.exe` une minute après son démarrage. Amadey utilise `rundll32.exe` pour exécuter ses modules de vol d'informations, `cred64.dll` et `clip64.dll` ([Splunk](https://www.splunk.com/en_us/blog/security/amadey-threat-analysis-and-detections.html)). La DLL chargée n'a pas été vérifiée dans cette image (`windows.dlllist --pid 7732` serait l'étape suivante).

## Chronologie reconstituée (21 mai 2023, UTC)

| Heure | Événement | Source |
|---|---|---|
| 22:27:41 | Démarrage du svchost 448 (Planificateur de tâches) | pslist |
| 22:30:56 | Exécution de oneetx.exe (5896) depuis le dossier Temp, parent 8844 disparu | pslist, filescan |
| 22:31:53 | oneetx.exe lance rundll32.exe (7732) | pslist |
| 22:36:09 | Lancement du client VPN Outline.exe | pslist |
| 22:40:10 | Lancement de tun2socks.exe par Outline | pslist |
| 22:43:56 | Première exécution de FTK Imager (réponse à incident) | pslist |
| 23:00:02 | Connexion de tun2socks.exe vers le serveur VPN 38.121.43.65:443 | netscan |
| 23:01:22 | Connexion de oneetx.exe vers 77.91.124.20:80, dans le tunnel | netscan |
| 23:02:28 | Seconde exécution de FTK Imager | pslist |
| 23:02:39 | Heure système de la capture | windows.info |
| 23:03:00 | Relance de oneetx.exe (5480) par le Planificateur de tâches | pslist |

## Techniques ATT&CK

| Tactique | Technique | Observation |
|---|---|---|
| Execution | T1204.002, Malicious File | oneetx.exe exécuté depuis le dossier Temp |
| Persistence | T1053.005, Scheduled Task | Relance par le svchost du Planificateur de tâches |
| Stealth | T1027.002, Software Packing | Zone RWX avec en-tête MZ dans oneetx.exe, hypothèse retenue |
| Stealth | T1055, Process Injection | Hypothèse alternative, confiance faible. L'injection vise normalement un autre processus, or la zone est dans oneetx.exe lui même |
| Stealth | T1218.011, Rundll32 | rundll32.exe lancé par oneetx.exe |
| Command and Control | T1071.001, Web Protocols | HTTP vers 77.91.124.20:80 |
| Command and Control | T1090 et T1573, Proxy et canal chiffré | Trafic du malware dans le tunnel Outline |

Les tactiques suivent la version actuelle d'ATT&CK, où Defense Evasion a été scindée en Stealth et Defense Impairment. L'analyse a ensuite été modélisée dans OpenCTI, voir le [dépôt cti-lab](https://github.com/celiantissier/cti-lab#redline-modélisé-dans-opencti).

## Indicateurs

| Type | Valeur | Confiance |
|---|---|---|
| Chemin | `C:\Users\Tammam\AppData\Local\Temp\c3912af058\oneetx.exe` | Élevée |
| IP | `77.91.124.20` (port 80) | Élevée, corroborée par VirusTotal |
| IP | `38.121.43.65` (port 443), serveur VPN Outline | Moyenne, outil légitime détourné |

## Détections tirées de l'analyse

Trois règles Sigma, publiées dans [detection-engineering](https://github.com/celiantissier/detection-engineering), visent les comportements plutôt que les indicateurs.

* Exécutable lancé depuis un sous-dossier hexadécimal du dossier Temp.
* `rundll32.exe` lancé par un exécutable situé dans le dossier Temp.
* Création d'une tâche planifiée qui pointe vers le dossier Temp.

## Ce que je retiens

* Comparer `pslist` et `psscan` dit aussi ce qui a disparu, et donc ce que la mémoire ne permet pas de conclure.
* Une adresse locale inattendue dans `netscan` a révélé le tunnel. Les champs secondaires d'une sortie méritent d'être lus.
* La prochaine étape serait l'analyse du disque du même poste pour établir le vecteur initial, extraire la tâche planifiée et récupérer le binaire.
