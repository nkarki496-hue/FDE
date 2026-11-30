# Drop the dataset pack here

Copy the pack's `.sql` files (`00_…sql` to `08_…sql`) into this folder. In the codespace you can drag them
from your computer onto this folder in the VS Code explorer.

Everything in this folder except this README is **git-ignored**, so the files stay in your codespace and are
never pushed to GitHub.

Then run, one stage at a time:

```bash
bash databases/meridian-retail-mysql/run_pack.sh base
```

See [`../run_pack.sh`](../run_pack.sh) for every stage.
