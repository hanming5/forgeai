//+------------------------------------------------------------------+
//|                                          PluginFeatureDemo.mq5  |
//|  Ejemplo ejecutable de la API de plugins de ForgeAI 0.8.0        |
//|                                                                  |
//|  No opera: es un script. Demuestra el contrato completo:         |
//|   1. Un IForgeAIFeatureProvider con estado propio.               |
//|   2. Registro, attach por prioridad, consulta y detach inverso.  |
//|   3. Validacion de esquema contra CSequential::InputSize().      |
//|   4. Diagnostico opcional y nombre de artefacto por identidad.   |
//+------------------------------------------------------------------+
#property copyright "ForgeAI"
#property version   "1.00"
#property script_show_inputs

#include <ForgeAI/ForgeAI.mqh>

input int InpBarrasHistoria = 300;   // Barras simuladas a procesar

//+------------------------------------------------------------------+
//| Proveedor de features: momento de corto plazo y su Z-Score.      |
//|                                                                  |
//| Un feature provider real mantiene su propio estado (aqui un      |
//| anillo de cierres) y NO toca la red: el host decide si lo usa.   |
//+------------------------------------------------------------------+
class CMomentumFeatureProvider : public IForgeAIFeatureProvider
{
private:
   double   m_closes[];
   int      m_capacity;
   int      m_count;
   int      m_head;
   bool     m_attached;
   string   m_schema;
   CForgeAIDiagnostics *m_diag;      // prestado: el host es el dueño

   double CloseAt(const int back) const   // 0 = mas reciente
   {
      if(back < 0 || back >= m_count) return EMPTY_VALUE;
      int idx = m_head - 1 - back;
      while(idx < 0) idx += m_capacity;
      return m_closes[idx];
   }

public:
   CMomentumFeatureProvider(const int capacity = 256)
      : m_capacity(capacity), m_count(0), m_head(0), m_attached(false),
        m_schema("mom_v1"), m_diag(NULL)
   {
      ArrayResize(m_closes, m_capacity);
      ArrayInitialize(m_closes, 0.0);
   }

   virtual string Name()     const { return "momentum_features"; }
   virtual string Version()  const { return "1.0.0"; }
   virtual int    Priority() const { return 20; }        // menor = antes
   virtual bool   Enabled()  const { return true; }

   //--- Esquema: el host DEBE incorporarlo a su etiqueta de artefacto.
   virtual string FeatureSchema() const { return m_schema; }
   virtual int    FeatureCount()  const { return 2; }

   virtual bool Attach(const SForgeAIPluginContext &ctx)
   {
      m_diag     = ctx.diagnostics;                      // puntero prestado
      m_attached = true;
      if(m_diag != NULL)
         m_diag.Info(5001, "momentum_features",
                     "attach en " + ctx.identity.Key());
      return true;
   }

   virtual void Detach()
   {
      if(m_diag != NULL && m_attached)
         m_diag.Info(5002, "momentum_features", "detach");
      m_attached = false;
      m_diag     = NULL;                                 // no retener punteros
   }

   void Push(const double close)
   {
      if(!MathIsValidNumber(close) || close <= 0.0) return;
      m_closes[m_head] = close;
      m_head = (m_head + 1) % m_capacity;
      if(m_count < m_capacity) m_count++;
   }

   bool Ready(const int needed = 21) const { return (m_count >= needed); }

   //--- out[0] = retorno de 5 barras; out[1] = Z-Score de ese retorno.
   virtual bool ComputeFeatures(vector &out)
   {
      out.Resize(0);
      if(!m_attached || !Ready(21)) return false;

      const int k = 5;
      double ret    = 0.0;
      double sum    = 0.0;
      double sumSq  = 0.0;
      int    usable = 0;

      for(int i = 0; i + k < m_count && i < 60; i++)
      {
         double now  = CloseAt(i);
         double prev = CloseAt(i + k);
         if(now == EMPTY_VALUE || prev == EMPTY_VALUE || prev <= 0.0) continue;
         double r = (now - prev) / prev;
         if(i == 0) ret = r;
         sum   += r;
         sumSq += r * r;
         usable++;
      }
      if(usable < 2) return false;

      double mean = sum / usable;
      double var  = (sumSq / usable) - mean * mean;
      double sd   = (var > 0.0) ? MathSqrt(var) : 0.0;
      double z    = (sd > 1e-12) ? (ret - mean) / sd : 0.0;

      if(!ForgeAI_Finite(ret, z)) return false;

      out.Init(2);
      out[0] = ret;
      out[1] = ForgeAI_InRange(z, -10.0, 10.0) ? z : 0.0;   // recorte defensivo
      return true;
   }
};

//+------------------------------------------------------------------+
//| Script                                                            |
//+------------------------------------------------------------------+
int OnStart()
{
   int failures = 0;

   //--- 1. Identidad y diagnostico (capa 0)
   SForgeAIIdentity id;
   id.Init(_Symbol, PERIOD_CURRENT, 20261205, "mom_v1", "demo", "plugin");
   CForgeAIDiagnostics diag(FORGEAI_LOG_INFO, 32, false);

   PrintFormat("[Demo] identidad: %s | semilla=%I64u",
               id.Key(), id.Seed());
   PrintFormat("[Demo] artefacto del modelo: %s",
               ForgeAI_BuildArtifactName("ForgeAI_Weights", id, ".bin"));

   //--- 2. Registro del plugin
   CMomentumFeatureProvider provider(256);
   CForgeAIPluginRegistry   registry;

   if(!registry.Register(&provider))
   {
      PrintFormat("[Demo] FAIL registro: %s", registry.LastErrorMessage());
      return INIT_FAILED;
   }
   if(registry.Register(&provider))   // duplicado: debe rechazarse
   {
      Print("[Demo] FAIL: se acepto un duplicado");
      failures++;
   }
   else
      PrintFormat("[Demo] OK duplicado rechazado (codigo %d)", registry.LastError());

   //--- 3. Contexto de servicios (punteros prestados)
   SForgeAIPluginContext ctx;
   ctx.identity    = id;
   ctx.diagnostics = &diag;
   ctx.model       = NULL;      // aqui no hay modelo entrenado
   ctx.feedback    = NULL;
   ctx.host        = NULL;
   ctx.createdAt   = TimeCurrent();

   int attached = registry.AttachAll(ctx);
   PrintFormat("[Demo] OK attach: %d (%s)", attached, registry.Summary());
   if(attached != 1) failures++;

   //--- 4. Serie sintetica: precio con tendencia + ciclo + ruido acotado
   ForgeAI_ApplySeed(id);
   int bars = MathMax(InpBarrasHistoria, 60);
   double price = 2000.0;
   for(int i = 0; i < bars; i++)
   {
      double drift = 0.0004 * MathSin(i / 17.0);
      double cycle = 0.0015 * MathSin(i / 6.0);
      double noise = 0.0008 * ((MathRand() / 32767.0) - 0.5);
      price *= (1.0 + drift + cycle + noise);
      provider.Push(price);
   }

   //--- 5. Features del plugin + validacion de esquema
   vector pluginFeats;
   if(!provider.ComputeFeatures(pluginFeats))
   {
      Print("[Demo] FAIL: ComputeFeatures devolvio false");
      failures++;
   }
   else
      PrintFormat("[Demo] OK features: ret=%.6f z=%.4f (schema=%s, count=%d)",
                  pluginFeats[0], pluginFeats[1],
                  provider.FeatureSchema(), provider.FeatureCount());

   // El host compone su vector final: N features base + las del plugin.
   const int baseFeatures = 3;
   int expectedInput = baseFeatures + provider.FeatureCount();

   CSequential *model = new CSequential();
   model.Add(new CDenseLayer(8, AF_TANH, INIT_GLOROT_UNIFORM, "h1"));
   model.Add(new CDenseLayer(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "out"));
   model.Compile(new CAdam(0.01), new CBinaryCrossEntropy());
   model.Build(expectedInput);

   if(model.InputSize() != expectedInput)
   {
      PrintFormat("[Demo] FAIL esquema: modelo=%d esperado=%d",
                  model.InputSize(), expectedInput);
      failures++;
   }
   else
      Print("[Demo] OK esquema coherente (base 3 + plugin 2 = 5 entradas)");

   //--- 6. Cierre ordenado: detach ANTES de destruir el contexto
   registry.DetachAll();
   if(registry.AttachedCount() != 0 || registry.IsAttached("momentum_features"))
   {
      Print("[Demo] FAIL: quedaron plugins adjuntos");
      failures++;
   }
   else
      Print("[Demo] OK detach: ningun plugin retiene punteros del host");

   if(model != NULL) { delete model; model = NULL; }

   PrintFormat("== PluginFeatureDemo: %s (%d fallos) ==",
               (failures == 0 ? "PASS" : "FAIL"), failures);
   return (failures == 0) ? INIT_SUCCEEDED : INIT_FAILED;
}
