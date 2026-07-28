# Nexus Configuration

## Initial login

```bash
sudo cat /opt/sonatype-work/nexus3/admin.password
```

Open:

```text
http://YOUR-EC2-PUBLIC-IP:8081
```

Use:

```text
Username: admin
Password: initial password from the file
```

## Create a Raw hosted repository

```text
Settings
→ Repositories
→ Create repository
→ raw (hosted)
```

Configuration:

```text
Name: raw-releases
Online: Enabled
Blob store: default
Deployment policy: Disable redeploy
Strict content type validation: Enabled
```

## Create a publisher role

```text
Role ID: github-actions-raw-publisher
Role name: GitHub Actions Raw Publisher
```

Privileges:

```text
nx-repository-view-raw-raw-releases-browse
nx-repository-view-raw-raw-releases-read
nx-repository-view-raw-raw-releases-add
```

## Create a publisher user

```text
User ID: github-actions-publisher
Status: Active
Role: github-actions-raw-publisher
```

## Test an upload

```bash
echo "ExcelCloud Nexus test" > nexus-test.txt

curl   --fail   --show-error   --user "github-actions-publisher:YOUR_PASSWORD"   --upload-file nexus-test.txt   "http://YOUR_EC2_PUBLIC_IP:8081/repository/raw-releases/test/nexus-test.txt"
```

Browse:

```text
Nexus
→ Browse
→ raw-releases
→ test
```
