//+------------------------------------------------------------------+
//|                                                 TestFeedback.mq5 |
//|     Pruebas de ciclo completo de feedback y promocion (0.8.0)    |
//|  Cubre: validacion de RegisterTrade, GetPnLHistory, reanudacion  |
//|  real del Champion tras un reinicio, InitOverride, rechazo de    |
//|  holdout invalido y RollbackToChampion.                          |
//+------------------------------------------------------------------+
#property copyright "ForgeAI"
#property version   "1.00"

#include <ForgeAI/ForgeAI.mqh>

//--- Semilla fija: el test debe fallar por un defecto, no por azar
#define TEST_SEED          424242
#define TEST_FEATURES      4
#define TEST_SAMPLES       64

int g_failures = 0;

void Check(const string what, const bool ok)
{
   if(!ok) g_failures++;
   PrintFormat("[%s] %s", (ok ? "OK  " : "FAIL"), what);
}

//--- Modelo pequeño pero real: 4 -> 8 (tanh) -> 1 (sigmoide)
CSequential *BuildModel()
{
   CSequential *m = new CSequential();
   m.Add(new CDenseLayer(8, AF_TANH, INIT_GLOROT_UNIFORM, "h1"));
   m.Add(new CDenseLayer(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "out"));
   m.Compile(new CAdam(0.10), new CBinaryCrossEntropy(), new CAccuracy());
   m.Build(TEST_FEATURES);
   m.SetVerbose(false);
   return m;
}

//--- Dataset separable por el signo de x0+x1. flip invierte las etiquetas
//    para forzar que el entrenamiento mueva los pesos de forma medible.
void BuildDataset(matrix &X, matrix &y, const bool flip)
{
   X.Init(TEST_SAMPLES, TEST_FEATURES);
   y.Init(TEST_SAMPLES, 1);
   for(int i = 0; i < TEST_SAMPLES; i++)
   {
      double a = ((double)((i * 7) % 11) - 5.0) / 5.0;
      double b = ((double)((i * 13) % 9) - 4.0) / 4.0;
      X[i][0] = a;
      X[i][1] = b;
      X[i][2] = a * b;
      X[i][3] = (a + b) * 0.5;
      bool positive = ((a + b) > 0.0);
      if(flip) positive = !positive;
      y[i][0] = positive ? 1.0 : 0.0;
   }
}

double Probe(CSequential *m)
{
   vector p;
   p.Init(TEST_FEATURES);
   p[0] = 0.40;
   p[1] = 0.35;
   p[2] = 0.14;
   p[3] = 0.375;
   return m.Predict(p);
}

int OnStart()
{
   ForgeAI_SetSeed(TEST_SEED);

   SForgeAIIdentity id;
   id.Init(_Symbol, PERIOD_CURRENT, 4242, "tf", "v2.0", "test");
   string champA = ForgeAI_BuildArtifactName("__TF_ChampionA", id, ".bin");
   string challA = ForgeAI_BuildArtifactName("__TF_ChallengerA", id, ".bin");
   string champB = ForgeAI_BuildArtifactName("__TF_ChampionB", id, ".bin");
   string challB = ForgeAI_BuildArtifactName("__TF_ChallengerB", id, ".bin");

   CForgeAIDiagnostics diag(FORGEAI_LOG_WARN, 16, false);

   //================================================================
   // 1. CAutoFeedback: validaciones de entrada y PnL
   //================================================================
   CSequential *model = BuildModel();
   CAutoFeedback fb;
   fb.Init(model, "TEST", 4242);
   fb.Enable(true);
   fb.SetConfidenceThresholds(0.50, 0.70);
   fb.SetMinBufferToTrain(9999);          // no entrenar durante el test

   vector feat;
   feat.Init(TEST_FEATURES);
   feat[0] = 0.10; feat[1] = -0.20; feat[2] = 0.05; feat[3] = -0.05;

   vector wrong;
   wrong.Init(TEST_FEATURES - 1);
   Check("RegisterTrade rechaza features desalineadas",
         !fb.RegisterTrade(900001, wrong, 1, 0.90));

   Check("RegisterTrade rechaza prob fuera de [0,1]",
         !fb.RegisterTrade(900002, feat, 1, 1.50));

   Check("RegisterTrade acepta prob alta", fb.RegisterTrade(900003, feat, 1, 0.90));
   Check("RegisterTrade idempotente por ticket", fb.RegisterTrade(900003, feat, 1, 0.85));

   Check("ApplyFeedbackExplicit acepta trade registrado",
         fb.ApplyFeedbackExplicit(900003, 1, -3.25, 0.90, feat, 0.5));

   vector pnl;
   Check("GetPnLHistory devuelve el PnL aplicado",
         fb.GetPnLHistory(pnl) && pnl.Size() == 1 && MathAbs(pnl[0] + 3.25) < 1e-12);
   Check("GetPnLHistory no altera el buffer", fb.GetBufferSize() == 1);

   //================================================================
   // 2. Champion persistido -> reinicio -> reanudacion real
   //================================================================
   matrix Xa, ya, Xb, yb;
   BuildDataset(Xa, ya, false);
   BuildDataset(Xb, yb, true);
   model.Fit(Xa, ya, 8, 150, 0.0);

   double pChamp = Probe(model);
   CChampionChallenger ccA(champA, challA);
   ccA.BindDiagnostics(&diag);
   Check("Init guarda el Champion inicial", ccA.Init(model, PROMOTE_BY_LOSS, 0.02));
   Check("HasChampion tras Init", ccA.HasChampion());
   Check("Init no evalua", ccA.GetEvaluationsCount() == 0 && !ccA.LastPromoted());

   // Mover los pesos vivos: si el entrenamiento no los cambia, el test
   // de reanudacion no probaria nada.
   model.Fit(Xb, yb, 8, 200, 0.0);
   double pMutated = Probe(model);
   Check("el entrenamiento mueve los pesos", MathAbs(pMutated - pChamp) > 1e-12);

   // Modelo nuevo (inicializacion aleatoria) + mismo fichero de Champion
   CSequential *reloaded = BuildModel();
   double pBefore = Probe(reloaded);
   Check("modelo nuevo parte de pesos distintos", MathAbs(pBefore - pChamp) > 1e-12);

   CChampionChallenger ccA2(champA, challA);
   ccA2.BindDiagnostics(&diag);
   Check("Init reanuda el Champion persistido", ccA2.Init(reloaded, PROMOTE_BY_LOSS, 0.02));
   double pResumed = Probe(reloaded);
   Check("pesos reanudados == Champion (no los vivos)",
         MathAbs(pResumed - pChamp) <= 1e-12 && MathAbs(pResumed - pMutated) > 1e-12);
   Check("reanudar no cuenta como evaluacion", ccA2.GetEvaluationsCount() == 0);

   //================================================================
   // 3. InitOverride sustituye el Champion (comportamiento v1)
   //================================================================
   CSequential *overrideModel = BuildModel();
   double pOverride = Probe(overrideModel);
   CChampionChallenger ccB(champB, challB);
   Check("InitOverride acepta el modelo", ccB.InitOverride(overrideModel, PROMOTE_BY_LOSS, 0.02));

   CSequential *afterOverride = BuildModel();
   CChampionChallenger ccB2(champB, challB);
   Check("Init resume lo que guardo InitOverride", ccB2.Init(afterOverride, PROMOTE_BY_LOSS, 0.02));
   double pAfterOverride = Probe(afterOverride);
   Check("InitOverride sustituyo el Champion",
         MathAbs(pAfterOverride - pOverride) <= 1e-12 &&
         MathAbs(pAfterOverride - pChamp) > 1e-12);

   //================================================================
   // 4. Holdout invalido y rollback
   //================================================================
   matrix badY;
   badY.Init(10, 1);
   int evalsBefore = ccB2.GetEvaluationsCount();
   Check("holdout invalido rechazado", !ccB2.EvaluateAndPromote(Xa, badY));
   Check("rechazo no cuenta como evaluacion", ccB2.GetEvaluationsCount() == evalsBefore);

   Check("RollbackToChampion restaura el fichero", ccB2.RollbackToChampion());
   Check("rollback incrementa rechazos", ccB2.GetRejectionsCount() == 1);
   Check("rollback deja los pesos del Champion",
         MathAbs(Probe(afterOverride) - pOverride) <= 1e-12);

   //================================================================
   // 5. Limpieza
   //================================================================
   FileDelete(champA, 0);
   FileDelete(challA, 0);
   FileDelete(champB, 0);
   FileDelete(challB, 0);
   if(model        != NULL) { delete model;         model        = NULL; }
   if(reloaded     != NULL) { delete reloaded;      reloaded     = NULL; }
   if(overrideModel!= NULL) { delete overrideModel; overrideModel= NULL; }
   if(afterOverride!= NULL) { delete afterOverride; afterOverride= NULL; }

   PrintFormat("== TestFeedback: %s (%d fallos) ==", (g_failures == 0 ? "PASS" : "FAIL"), g_failures);
   return (g_failures == 0) ? INIT_SUCCEEDED : INIT_FAILED;
}
