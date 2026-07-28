# Troubleshooting

## Nexus service does not start

```bash
sudo systemctl status nexus
sudo journalctl -u nexus -n 200 --no-pager
```

## Nexus is running but the browser cannot connect

Check the local port:

```bash
curl -I http://127.0.0.1:8081
sudo ss -lntp | grep 8081
```

Check the EC2 security group and confirm port 8081 is allowed from your current IP.

## Permission errors

```bash
sudo chown -R nexus:nexus   /opt/sonatype   /opt/sonatype-work/nexus3
```

Restart:

```bash
sudo systemctl restart nexus
```

## Check disk usage

```bash
df -h
sudo du -sh /opt/sonatype-work/nexus3
```

## GitHub Actions receives HTTP 401

Verify:

- `NEXUS_USERNAME`
- `NEXUS_PASSWORD`
- The Nexus user is active
- The user has the expected role

## GitHub Actions receives HTTP 403

Authentication worked, but the user does not have sufficient privileges. Confirm the role includes browse, read, and add for `raw-releases`.

## GitHub Actions cannot connect

GitHub-hosted runners must be able to reach the EC2 instance. A security group restricted only to your home IP will block GitHub-hosted runners.
