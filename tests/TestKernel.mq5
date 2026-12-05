//+------------------------------------------------------------------+
//|                                                   TestKernel.mq5 |
//|        Prueba de humo de la capa Kernel (ForgeAI 0.8.0)          |
//|  Compila y ejecuta: identidad, diagnostico, plugins,             |
//|  Champion/Challenger v2 y RuntimeOptimizer endurecido.           |
//+------------------------------------------------------------------+
#property copyright "ForgeAI"
#property version   "1.00"

#include <ForgeAI/ForgeAI.mqh>

//--- Plugin de ejemplo (feature provider)
class CDummyFeatureProvider : public IForgeAIFeatureProvider
{
public:
   virtual string Name()    const { return "dummy_features"; }
   virtual string Version() const { return "1.0"; }
   virtual int    Priority() const { return 10; }
   virtual string FeatureSchema() const { return "dummy_v1"; }
   virtual int    FeatureCount()  const { return 2; }
   virtual bool   ComputeFeatures(vector &out)
   {
      out.Init(2);
      out[0] =  1.0;
      out[1] = -1.0;
      return true;
   }
};

int g_failures = 0;

void Check(const string what, const bool ok)
{
   if(!ok) g_failures++;
   PrintFormat("[%s] %s", (ok ? "OK  " : "FAIL"), what);
}

int OnStart()
{
   //--- 1. Identidad determinista y nombres de artefacto
   SForgeAIIdentity id;
   id.Init(_Symbol, PERIOD_CURRENT, 777, "f9", "v9.9", "test");
   Check("identity resuelve PERIOD_CURRENT", id.timeframe == (ENUM_TIMEFRAMES)Period());
   Check("seed estable", id.Seed() == id.Seed());
   SForgeAIIdentity id2 = id;
   Check("misma clave = mismo espacio", ForgeAI_SameSpace(id, id2));
   string name = ForgeAI_BuildArtifactName("Weights", id, ".bin");
   Check("nombre incluye simbolo/schema/version",
         StringFind(name, id.symbol) >= 0 && StringFind(name, "f9") >= 0 && StringFind(name, "v9.9") >= 0);
   Check("nombre termina en .bin", StringSubstr(name, StringLen(name) - 4) == ".bin");

   //--- 2. Diagnostico con deduplicacion
   CForgeAIDiagnostics diag(FORGEAI_LOG_INFO, 8, false);
   diag.Warn(100, "test", "aviso unico");
   int before = diag.Total();
   diag.Throttled("k1", FORGEAI_LOG_WARN, 101, "test", "repetido", 60);
   int afterFirst = diag.Total();
   diag.Throttled("k1", FORGEAI_LOG_WARN, 101, "test", "repetido", 60);
   int afterSecond = diag.Total();
   Check("throttle emite una vez", (afterFirst == before + 1) && (afterSecond == afterFirst));
   Check("contadores coherentes", diag.ErrorCount() == 0);

   //--- 3. Registro de plugins
   CForgeAIPluginRegistry registry;
   CDummyFeatureProvider provider;
   SForgeAIPluginContext ctx;
   ctx.identity    = id;
   ctx.diagnostics = &diag;
   ctx.model       = NULL;
   ctx.feedback    = NULL;
   ctx.host        = NULL;
   ctx.createdAt   = TimeCurrent();

   Check("registro de plugin", registry.Register(&provider));
   Check("duplicado rechazado", !registry.Register(&provider));
   Check("attach", registry.AttachAll(ctx) == 1);
   Check("attached", registry.IsAttached("dummy_features"));
   IForgeAIPlugin *registered = registry.ByName("dummy_features");
   vector feats;
   Check("ComputeFeatures", provider.ComputeFeatures(feats) && feats.Size() == 2);
   Check("ByName devuelve la instancia", registered != NULL && registered.Name() == "dummy_features");
   registry.DetachAll();
   Check("detach", !registry.IsAttached("dummy_features"));

   //--- 4. Champion/Challenger v2
   CSequential *model = new CSequential();
   model.Add(new CDenseLayer(8, AF_RELU, INIT_GLOROT_UNIFORM, "h1"));
   model.Add(new CDenseLayer(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "out"));
   model.Compile(new CAdam(0.01), new CBinaryCrossEntropy(), new CAccuracy());
   model.Build(4);

   SForgeAIIdentity ccId;
   ccId.Init(_Symbol, PERIOD_CURRENT, 777, "cc", "test", "kernel");
   string champPath = ForgeAI_BuildArtifactName("__CC_Test_Champion", ccId, ".bin");
   string challPath = ForgeAI_BuildArtifactName("__CC_Test_Challenger", ccId, ".bin");

   CChampionChallenger cc(champPath, challPath);
   cc.BindDiagnostics(&diag);
   Check("CC init crea champion", cc.Init(model, PROMOTE_BY_LOSS, 0.02));
   Check("CC champion existe", cc.HasChampion());

   matrix X;
   X.Init(20, 4);
   matrix y;
   y.Init(20, 1);
   for(int i = 0; i < 20; i++)
   {
      for(int j = 0; j < 4; j++) X[i][j] = (double)(((i + j) % 3) - 1);
      y[i][0] = (i % 2 == 0) ? 1.0 : 0.0;
   }
   bool firstPromotion = cc.EvaluateAndPromote(X, y);
   Check("CC primera evaluacion decide", cc.GetEvaluationsCount() == 1);
   Check("CC contadores coherentes",
         cc.GetPromotionsCount() + cc.GetRejectionsCount() == cc.GetEvaluationsCount());
   PrintFormat("[CC] first=%s prom=%d rej=%d mejora=%.4f",
               (firstPromotion ? "PROMOTE" : "ROLLBACK"),
               cc.GetPromotionsCount(), cc.GetRejectionsCount(), cc.LastImprovementPct());

   // Hoguera de validacion: un holdout con dimensiones incorrectas debe rechazarse
   matrix badY;
   badY.Init(10, 1);
   Check("CC rechaza holdout invalido", !cc.EvaluateAndPromote(X, badY));

   //--- 5. RuntimeOptimizer endurecido
   CRuntimeOptimizer opt;
   opt.Init(OPTIM_GRID, METRIC_SHARPE, 100, 30, 0.03);
   Check("parametro sin nombre rechazado", !opt.AddParam("", 0, 1, 1, 0.5, false));
   Check("parametro duplicado rechazado",
         opt.AddParam("p1", 1, 10, 1, 5, true) && !opt.AddParam("p1", 1, 10, 1, 5, true));
   Check("champion sin medir", !opt.IsChampionMeasured());
   SParamSet champOut;
   Check("GetChampionParams", opt.GetChampionParams(champOut) && ArraySize(champOut.values) == 1);
   opt.Reset();
   Check("Reset conserva definicion", opt.GetParamCount() == 1 && !opt.IsChampionMeasured());

   //--- Limpieza de artefactos de prueba
   FileDelete(champPath, 0);
   FileDelete(challPath, 0);
   if(model != NULL) { delete model; model = NULL; }

   PrintFormat("== TestKernel: %s (%d fallos) ==", (g_failures == 0 ? "PASS" : "FAIL"), g_failures);
   return (g_failures == 0) ? INIT_SUCCEEDED : INIT_FAILED;
}
