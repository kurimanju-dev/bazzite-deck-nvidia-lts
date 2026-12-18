# NVIDIA 580 Deck development

Use docs/nvidia-legacy/README.md for the test record and release procedure. Keep the upstream checkout disposable. Change legacy/configure.py and the Pascal workflow together if upstream changes the build interface. Avoid hand edits to generated files or hardcoded kernel package versions. Inspect the resolved matrix after every pin change. A second target, nvidia-open, or a mismatch between akmods and kernel invalidates the run.

Keep validation read-only. Never pass repository credentials into the OS build. Use a separate job for signing and promotion. Never publish from pull requests. Preserve upstream licenses. Avoid collecting identifiers or private logs in public issues. Only mark hardware as validated after physical observation. Changes to the existing Fedora installation, disks or firmware require separate instructions from the owner.
