Hand-written vendor policy on top of the generated stock policy in ../vendor (D5=B).
Each rule fixes a denial seen on Lineage 23.2 (Workdir docs/SELINUX-TRIAGE.md, "Recapture on
lineage-4"); the stock A13 policy did not need it or did not grant it. Kept apart so that
Workdir tools/regen-vendor-sepolicy.sh can regenerate ../vendor without losing these.
