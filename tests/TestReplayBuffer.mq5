//+------------------------------------------------------------------+
//|                                            TestReplayBuffer.mq5 |
//|     Orden temporal, recencia y persistencia de CReplayBuffer     |
//|                                                                  |
//|  El holdout de ChampionChallenger toma las ULTIMAS filas como    |
//|  "lo mas reciente". Si el buffer no entrega orden cronologico o  |
//|  si el bloque balanceado se queda con las muestras antiguas, el  |
//|  aprendizaje online se congela y el holdout miente.              |
//+------------------------------------------------------------------+
#property copyright "ForgeAI"
#property version   "1.00"

#include <ForgeAI/ForgeAI.mqh>

#define TRB_FEATURES 4

int g_failures = 0;

void Check(const string what, const bool ok)
{
   if(!ok) g_failures++;
   PrintFormat("[%s] %s", (ok ? "OK  " : "FAIL"), what);
}

vector MakeFeat(const double seed)
{
   vector f;
   f.Init(TRB_FEATURES);
   for(int j = 0; j < TRB_FEATURES; j++) f[j] = seed + j;
   return f;
}

//--- Estratos: dir segun i%5, ganador segun i%3, para que ningun estrato
//    quede vacio y sus tamanos sean distintos (asi la recencia se nota).
void AddSample(CReplayBuffer &rb, const int i)
{
   int    dir = ((i % 5) < 3) ? 1 : -1;
   bool   win = ((i % 3) != 0);
   double pnl = win ? 5.0 : -5.0;
   vector f = MakeFeat((double)i);
   rb.Add((ulong)(1000 + i), dir, pnl, win ? 1.0 : 0.0, f, 0.0);
}

int OnStart()
{
   //================================================================
   // 1. Orden cronologico: 0 = la mas antigua
   //================================================================
   CReplayBuffer rb(10);
   for(int i = 0; i < 14; i++) AddSample(rb, i);

   matrix X, y;
   Check("GetMatrices devuelve datos", rb.GetMatrices(X, y));
   Check("capacidad respetada", rb.Size() == 10 && X.Rows() == 10);
   Check("primera fila = mas antigua conservada (4)",
         MathAbs(X[0][0] - 4.0) < 1e-12);
   Check("ultima fila = mas reciente (13)",
         MathAbs(X[X.Rows() - 1][0] - 13.0) < 1e-12);

   //================================================================
   // 2. Bloque balanceado: usa las muestras MAS RECIENTES
   //================================================================
   CReplayBuffer rbBal(12);
   for(int i = 0; i < 30; i++) AddSample(rbBal, i);

   matrix Xb, yb;
   Check("bloque balanceado disponible", rbBal.GetBalancedMatrices(Xb, yb));
   Check("bloque balanceado 4 estratos x 2", Xb.Rows() == 8);

   bool hasNewest = false;
   for(ulong r = 0; r < Xb.Rows(); r++)
      if(MathAbs(Xb[r][0] - 29.0) < 1e-12) hasNewest = true;
   Check("el bloque incluye la operacion mas reciente (29)", hasNewest);

   //================================================================
   // 3. Mezcla con anclas: entran las anclas mas recientes
   //================================================================
   for(int a = 0; a < 6; a++) { vector fa = MakeFeat(100.0 + a); rbBal.AddAnchorExperience(fa, (a % 2 == 0) ? 1.0 : 0.0, 1); }
   Check("anclas registradas", rbBal.AnchorSize() == 6);

   matrix Xm, ym;
   Check("bloque mezclado disponible", rbBal.GetMixedMatrices(Xm, ym, 0.30));
   Check("mezcla = online + anclas", Xm.Rows() > 8 && Xm.Rows() <= 14);
   Check("la primera ancla es la mas reciente (105)",
         Xm.Rows() > 8 && MathAbs(Xm[8][0] - 105.0) < 1e-12);

   //================================================================
   // 4. Persistencia: mismo orden y mismas anclas tras recargar
   //================================================================
   string path = "__TRB_Test.bin";
   Check("SaveToFile", rbBal.SaveToFile(path, 0));

   CReplayBuffer rbLoaded(10);
   Check("LoadFromFile", rbLoaded.LoadFromFile(path, 0));
   Check("tamano preservado", rbLoaded.Size() == rbBal.Size());
   Check("anclas preservadas", rbLoaded.AnchorSize() == rbBal.AnchorSize());

   matrix Xl, yl;
   Check("matrices tras recargar", rbLoaded.GetMatrices(Xl, yl));
   Check("orden preservado (18 -> 29)",
         MathAbs(Xl[0][0] - 18.0) < 1e-12 &&
         MathAbs(Xl[Xl.Rows() - 1][0] - 29.0) < 1e-12);

   //================================================================
   // 5. Reducir capacidad conserva lo mas reciente
   //================================================================
   rbLoaded.SetCapacity(10);
   Check("capacidad reducida", rbLoaded.Capacity() == 10 && rbLoaded.Size() == 10);
   matrix Xs, ys;
   Check("matrices tras reducir", rbLoaded.GetMatrices(Xs, ys));
   Check("sigue terminando en 29", MathAbs(Xs[Xs.Rows() - 1][0] - 29.0) < 1e-12);

   //================================================================
   // 6. Features de otra dimension se descartan, no rompen
   //================================================================
   vector bad;
   bad.Init(TRB_FEATURES - 1);
   bad[0] = -999.0;
   rbLoaded.Add(999999, 1, 1.0, 1.0, bad, 0.0);
   matrix Xd, yd;
   Check("dimension distinta filtrada",
         rbLoaded.GetMatrices(Xd, yd) && Xd.Cols() == TRB_FEATURES);
   bool leaked = false;
   for(ulong r = 0; r < Xd.Rows(); r++)
      for(ulong c = 0; c < Xd.Cols(); c++)
         if(MathAbs(Xd[r][c] + 999.0) < 1e-12) leaked = true;
   Check("la fila invalida no entra en la matriz", !leaked);

   FileDelete(path, 0);
   PrintFormat("== TestReplayBuffer: %s (%d fallos) ==",
               (g_failures == 0 ? "PASS" : "FAIL"), g_failures);
   return (g_failures == 0) ? INIT_SUCCEEDED : INIT_FAILED;
}
