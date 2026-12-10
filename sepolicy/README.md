# arctic SELinux policy

| Dir | Partition | What |
|---|---|---|
| `vendor/` | vendor | arctic part: Xiaomi / Longcheer daemons and HALs (mi*, displayfeature, citsensorservice, face unlock, fingerprint chips, thermal, touch), the Xiaomi partitions, and arctic additions to Unisoc or platform domains. |
| `odm/` | odm | Stock odm policy (fingerprint HALs). |
| `system_ext/` | system_ext | Stock (HyperOS) system-side property labels the stock vendor reads. |

The Unisoc platform part (vendor + system_ext) is the shared `device/unisoc/sepolicy_vndr` repo,
included from BoardConfig.mk; it must not name anything declared here.

## Conventions
- One `<domain>.te` per source domain. Types that belong to a domain (`X`, `X_exec`, `X_tmpfs`) are
  declared in its file; the others are in `attributes.te`, `device.te`, `file.te`, `property.te`,
  `service.te` and `hwservice.te`.
- A rule goes in `vendor/` if it names any arctic type or is Xiaomi-specific, otherwise in
  device/unisoc/sepolicy_vndr.
- Rules the stock A13 policy did not have sit under a `# A16 (not granted by stock):` comment with
  the reason they were added (the denial they fix).

## Origin
Converted from the stock OS3.0.5.0.WBVINXM vendor/odm policy (compiled CIL, translated through the
33.0 compat mapping):
- domains with no process on this build (binaries or apps not shipped) removed, with their types,
  rules and contexts;
- the stock rules rewritten with the platform macros (init_daemon_domain, hal_server_domain,
  binder_call, get_prop, ...; permission sets as r_file_perms etc.) where a macro expands to
  exactly rules stock had; what is left is stock rules no macro covers;
- unused types (no rule, or only labelling files of removed daemons) removed.
Each step was checked against the compiled policy (no permission added or lost except where stated).
