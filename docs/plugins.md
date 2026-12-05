# Extending ForgeAI with plugins

ForgeAI 0.8.0 introduced `core/Kernel.mqh`, a dependency-free layer that holds the
three contracts every module needs — **artifact identity**, **diagnostics** and
**validation** — plus a small plugin API so a strategy can add features or risk
gates without editing the library.

This page is the contract for that API. `docs/ARCHITECTURE.md` explains where it
sits in the dependency graph; `examples/PluginFeatureDemo.mq5` is a complete,
compiling and runnable consumer.

> **What MQL5 allows.** There is no `dlopen`: plugins are linked at compile time.
> "Plugin" here means *a class you register with a registry*, not a binary you
> load from disk. That is a deliberate limit — it keeps the library auditable and
> keeps a plugin from running code the user did not compile.

---

## 1. The three contracts

| Contract | Type | What it gives you | Ownership |
|---|---|---|---|
| Identity | `SForgeAIIdentity` | Symbol, timeframe, magic, feature schema, artifact version and user tag; `Key()` for logs, `Seed()` (FNV-1a) for reproducible training | Value type, copy freely |
| Artifact name | `ForgeAI_BuildArtifactName(prefix, id, ext)` | One implementation of the file-naming scheme, so two modules cannot silently share a file | Returns a string |
| Diagnostics | `CForgeAIDiagnostics` | Levels `TRACE/INFO/WARN/ERROR/FATAL`, per-code throttling, circular history, counters, `Summary()` | **Borrowed pointer**; the host owns it. Modules must work with `NULL` |
| Validation | `SForgeAICheck` + `ForgeAI_Check`, `ForgeAI_InRange`, `ForgeAI_Finite`, `ForgeAI_SanitizeToken` | Accumulate errors in `OnInit` instead of a chain of `if`s | Value type |

Every module in the tree uses these. A plugin must use them too — that is how a
host can log a plugin failure with the same code path as a layer failure.

---

## 2. Interfaces

```mql5
class IForgeAIPlugin
{
public:
   virtual string Name()     const;                       // unique, non-empty
   virtual string Version()  const;                       // "1.0.0"
   virtual ENUM_FORGEAI_PLUGIN_KIND Kind() const;         // FEATURE/MODEL/RISK/TELEMETRY/OTHER
   virtual int    Priority() const;                       // lower attaches first (default 50)
   virtual bool   Enabled()  const;                       // false = registered but never attached
   virtual bool   Attach(const SForgeAIPluginContext &ctx);
   virtual void   Detach();
   virtual ~IForgeAIPlugin();
};
```

`IForgeAIFeatureProvider` extends it for feature engineering:

```mql5
class IForgeAIFeatureProvider : public IForgeAIPlugin
{
public:
   virtual ENUM_FORGEAI_PLUGIN_KIND Kind() const { return FORGEAI_PLUGIN_FEATURE; }
   virtual string FeatureSchema() const;                  // e.g. "mom_v1"
   virtual int    FeatureCount()  const;                  // must match what you emit
   virtual bool   ComputeFeatures(vector &out);           // false = not ready
};
```

`Attach` and `Detach` **must be idempotent**: a host may attach twice after a
reload and must not get duplicated state.

---

## 3. Lifecycle

```mql5
CForgeAIPluginRegistry   registry;
CMomentumFeatureProvider provider(256);

if(!registry.Register(&provider))            // rejects NULL, empty name, duplicates, > 32
   return INIT_FAILED;

SForgeAIPluginContext ctx;
ctx.identity    = id;                        // SForgeAIIdentity
ctx.diagnostics = &diag;                     // borrowed, may be NULL
ctx.model       = model;                     // CSequential*, borrowed, may be NULL
ctx.feedback    = &feedback;                 // CAutoFeedback*, borrowed, may be NULL
ctx.host        = this;                      // your EA/script, borrowed
ctx.createdAt   = TimeCurrent();

int attached = registry.AttachAll(ctx);      // order: Priority(), then Name()

// ... use the plugins ...

registry.DetachAll();                        // reverse order, before the host dies
```

Guarantees:

- `AttachAll` attaches in `Priority()` then `Name()` order, skipping `Enabled()==false`,
  and returns how many succeeded.
- `DetachAll` walks the registry **backwards**, so a plugin can depend on a
  lower-priority one still being attached while it detaches.
- The registry **never deletes** a plugin. Ownership stays with the caller, because
  a registry that deletes what it did not create is a double-free waiting to happen.
- Capacity is `FORGEAI_KERNEL_MAX_PLUGINS` (32) and `LastError()` /
  `LastErrorMessage()` explain any rejection.

**Rule:** call `DetachAll()` in `OnDeinit` *before* destroying anything whose
pointer you passed in the context. Otherwise a plugin that kept `ctx.diagnostics`
is holding a dangling pointer. `PluginFeatureDemo.mq5` shows the correct order.

---

## 4. Feature providers and schema safety

The plugin's features are *appended* to the host vector. The host decides the
final layout, and it must verify it:

```mql5
const int baseFeatures = 3;
int expectedInput = baseFeatures + provider.FeatureCount();

CSequential *model = new CSequential();
model.Add(new CDenseLayer(8, AF_TANH));
model.Add(new CDenseLayer(1, AF_SIGMOID));
model.Compile(new CAdam(0.01), new CBinaryCrossEntropy());
model.Build(expectedInput);

if(model.InputSize() != expectedInput) { /* refuse to trade */ }
```

Two failure modes this prevents:

1. **Silent column shift** — the model trains on feature *k* while you feed
   feature *k+1*. It learns, and it is learning noise. `CAutoFeedback::RegisterTrade`
   already rejects `features.Size() != InputSize()`; do the same in your host.
2. **Artifact collision** — if the plugin changes its feature definition but the
   model file keeps the old name, you load weights that expect a different layout.
   Put `provider.FeatureSchema()` into `SForgeAIIdentity::schema` so the file name
   changes with the schema.

---

## 5. Diagnostics: optional, but then quiet

```mql5
if(m_diag != NULL)
   m_diag.Info(5001, "momentum_features", "attach en " + ctx.identity.Key());
```

- Accept `NULL` and do nothing. A missing diagnostics bus is not an error.
- Anything that can fire per tick goes through
  `Throttled(key, level, code, source, message, cooldownSeconds)`. A `Print` per
  tick is a defect: it floods the journal and hides the real failure.
- Use the plugin's own `source` string so the host can filter.
- Reserve a code range per plugin (e.g. 5000–5999) to avoid collisions.

---

## 6. What a plugin must not do

| Not allowed | Why |
|---|---|
| Place, modify or close trades | A feature provider that trades is a strategy hiding as infrastructure; the host owns execution |
| Read account/terminal state, open charts or files it did not create | Keeps the plugin testable outside a live terminal |
| `delete` a pointer it received in the context | They are borrowed; the host owns them |
| Assume another plugin is attached | Same-priority order is only guaranteed by `Name()`; depend on nothing |
| Take a name already in the registry | Duplicates are rejected; pick a namespaced name (`vendor_module`) |
| Write `ForgeAI_*` artifact names directly | Use `ForgeAI_BuildArtifactName()` so the identity scheme stays single-source |

---

## 7. Reference implementation

`examples/PluginFeatureDemo.mq5` (a script, it does not trade) implements a
`CMomentumFeatureProvider` that keeps a ring buffer of closes and emits two
features — a 5-bar return and its Z-Score — then:

1. registers it and proves duplicate registration is rejected;
2. attaches it with a real `SForgeAIPluginContext`;
3. validates `baseFeatures + FeatureCount()` against `CSequential::InputSize()`;
4. detaches before the context dies and asserts `AttachedCount() == 0`.

Compile it like any program and drag it onto a chart; it prints a `PASS/FAIL`
line and never opens an order.

---

## 8. Checklist for a plugin PR

- [ ] Unique `Name()`; namespaced if it could collide.
- [ ] `Attach`/`Detach` idempotent; no state survives `Detach`.
- [ ] Works with `ctx.diagnostics == NULL` and logs nothing per tick.
- [ ] `FeatureCount()` equals the size `ComputeFeatures()` writes.
- [ ] `FeatureSchema()` is versioned and included in the artifact identity.
- [ ] No trading calls, no file ownership, no `delete` of borrowed pointers.
- [ ] A test in `tests/` (or an unused-elsewhere branch of an existing one) proves
      the contract, and the full gate is green:
      `powershell -ExecutionPolicy Bypass -File tools\ci\run_audits.ps1 -SkipRun`.
