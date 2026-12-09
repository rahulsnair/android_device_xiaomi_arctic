# arctic SELinux policy

| Dir | Partition | What |
|---|---|---|
| `unisoc/vendor/` | vendor | Unisoc SoC part (ums9230 / T7250 platform: modem, WCN, GNSS, camera, codec2, Trusty, UFS labels, ...). Must not name a type or attribute declared in `vendor/`, so it can become a shared Unisoc repo later (like `device/mediatek/sepolicy_vndr`). |
| `vendor/` | vendor | arctic part: Xiaomi / Longcheer daemons and HALs (mi*, displayfeature, citsensorservice, face unlock, fingerprint chips, thermal, touch), the Xiaomi partitions, and arctic additions to Unisoc or platform domains. |
| `odm/` | odm | Stock odm policy (fingerprint HALs). |
| `system_ext/` | system_ext | Unisoc/Xiaomi public types the stock vendor expects, IMS, stock property labels. |

## Conventions
- One `<domain>.te` per source domain. Types that belong to a domain (`X`, `X_exec`, `X_tmpfs`) are
  declared in its file; the others are in `attributes.te`, `device.te`, `file.te`, `property.te`,
  `service.te` and `hwservice.te`.
- A rule goes in `vendor/` if it names any arctic type, otherwise in `unisoc/vendor/`.
- Rules the stock A13 policy did not have sit under a `# A16 (not granted by stock):` comment with
  the reason they were added (the denial they fix).

## Origin
Converted from the stock OS3.0.5.0.WBVINXM vendor/odm policy (compiled CIL, translated through the
33.0 compat mapping). The domains that have no process on this build (their binaries or apps are
not shipped) were removed in A5 batch 1 (2026-12-10). Many rules are still raw `allow` lines in the
stock form; they are being rewritten with the platform macros domain by domain.
