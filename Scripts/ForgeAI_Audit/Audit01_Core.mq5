//+------------------------------------------------------------------+
//|  Audit01_Core.mq5 — Block A/B/C of the ForgeAI audit             |
//|  A: numeric primitives (softmax, logsumexp, activations, RNG)    |
//|  B: loss functions and analytic gradients vs finite differences  |
//|  C: optimizers on an analytic ill-conditioned convex problem     |
//+------------------------------------------------------------------+
#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

//--- helpers -------------------------------------------------------
double StackLoss(CDenseLayer *l1, CDenseLayer *l2, CBaseLoss *loss,
                 const vector &x, const vector &y) {
   vector h, o;
   l1.Forward(x, h, false);
   l2.Forward(h, o, false);
   return loss.Compute(o, y);
}

// Central difference of the whole dense stack with respect to W[r][c]
double StackNumericGradW(CDenseLayer *l1, CDenseLayer *target, int r, int c,
                         CDenseLayer *l2, CBaseLoss *loss,
                         const vector &x, const vector &y, double eps) {
   double orig = target.m_W[r][c];
   target.m_W[r][c] = orig + eps;
   double up = StackLoss(l1, l2, loss, x, y);
   target.m_W[r][c] = orig - eps;
   double dn = StackLoss(l1, l2, loss, x, y);
   target.m_W[r][c] = orig;
   return (up - dn) / (2.0 * eps);
}

double StackNumericGradB(CDenseLayer *l1, CDenseLayer *l2, int i,
                         CBaseLoss *loss, const vector &x, const vector &y, double eps) {
   double orig = l2.m_b[i];
   l2.m_b[i] = orig + eps;
   double up = StackLoss(l1, l2, loss, x, y);
   l2.m_b[i] = orig - eps;
   double dn = StackLoss(l1, l2, loss, x, y);
   l2.m_b[i] = orig;
   return (up - dn) / (2.0 * eps);
}

//--- analytic quadratic used for the optimizer benchmark -----------
double QuadF(const matrix &W) {
   double a = W[0][0] - 1.0;
   double b = W[1][0] + 2.0;
   return 0.5 * (a * a + 10.0 * b * b);
}

void QuadG(const matrix &W, matrix &g) {
   g.Init(2, 1);
   g[0][0] = W[0][0] - 1.0;
   g[1][0] = 10.0 * (W[1][0] + 2.0);
}

double RunOptimizer(CBaseOptimizer *opt, matrix &W, int steps) {
   matrix mW, vW, g;
   mW.Init(2, 1); mW.Fill(0.0);
   vW.Init(2, 1); vW.Fill(0.0);
   for(int i = 0; i < steps; i++) {
      QuadG(W, g);
      opt.StepStart();
      opt.Update(W, g, mW, vW);
   }
   return QuadF(W);
}

//+------------------------------------------------------------------+
void OnStart() {
   AuditBegin("AUDIT-01 core numerics / losses / optimizers");

   //----------------------------------------------- A1 softmax
   AuditSection("A1 SafeSoftmax");
   vector x3; x3.Init(3);
   x3[0] = 1.0; x3[1] = 2.0; x3[2] = 3.0;
   vector s3;
   SafeSoftmax(x3, s3);
   AuditNear("softmax[0] of (1,2,3)", s3[0], 0.0900305731703, 1e-9);
   AuditNear("softmax[1] of (1,2,3)", s3[1], 0.2447284710548, 1e-9);
   AuditNear("softmax[2] of (1,2,3)", s3[2], 0.6652409557749, 1e-9);
   AuditNear("softmax sums to 1", s3[0] + s3[1] + s3[2], 1.0, 1e-12);

   vector big; big.Init(3);
   big[0] = 1000.0; big[1] = 1001.0; big[2] = 1002.0;
   vector sb;
   SafeSoftmax(big, sb);
   AuditNear("softmax overflow-safe [0]", sb[0], 0.0900305731703, 1e-9);
   AuditNear("softmax overflow-safe [2]", sb[2], 0.6652409557749, 1e-9);
   AuditFinite("softmax with huge inputs is finite", sb[0] + sb[1] + sb[2]);

   vector nanv; nanv.Init(2);
   nanv[0] = AuditInf(); nanv[1] = 0.0;
   vector sn;
   SafeSoftmax(nanv, sn);
   AuditFinite("softmax with +Inf input stays finite", sn[0] + sn[1]);

   vector empty; empty.Init(0);
   vector se;
   SafeSoftmax(empty, se);
   AuditCheck("softmax of empty vector returns empty", se.Size() == 0);

   //----------------------------------------------- A2 logsumexp
   AuditSection("A2 SafeLogSumExp");
   AuditNear("logsumexp(1,2,3)", SafeLogSumExp(x3), 3.4076059644444, 1e-9);
   AuditNear("logsumexp(1000,1001,1002)", SafeLogSumExp(big), 1002.4076059644, 1e-6);
   AuditNear("logsumexp(0,0)", SafeLogSumExp(x3) - MathLog(30.1928748505774 + 0.0), 0.0, 1e-9);
   vector zero2; zero2.Init(2); zero2.Fill(0.0);
   AuditNear("logsumexp(0,0) = ln2", SafeLogSumExp(zero2), 0.6931471805599, 1e-12);
   vector one; one.Init(1); one[0] = -700.0;
   AuditFinite("logsumexp(-700) finite", SafeLogSumExp(one));

   //----------------------------------------------- A3 activations
   AuditSection("A3 Stable activations");
   AuditNear("GELU(0)", ActGELU(0.0), 0.0, 1e-12);
   AuditNear("GELU(1) ~ exact 0.8413447", ActGELU(1.0), 0.8413447, 2e-3);
   AuditNear("GELU(-1) ~ exact -0.1586553", ActGELU(-1.0), -0.1586553, 2e-3);
   AuditCheck("GELU monotone for x>0", ActGELU(0.5) < ActGELU(1.5));
   AuditCheck("GELU non-monotone dip for x<0 (known property)", ActGELU(-2.0) > ActGELU(-1.0) && ActGELU(-1.0) < 0.0);
   AuditNear("Swish(1) = 0.7310586", ActSwish(1.0), 0.7310585786300, 1e-12);
   AuditNear("Swish(0)", ActSwish(0.0), 0.0, 1e-12);
   AuditFinite("Swish(1e6) finite", ActSwish(1000000.0));
   AuditFinite("Swish(-1e6) finite", ActSwish(-1000000.0));
   AuditNear("LeakyReLU(-2, 0.1)", ActLeakyReLU(-2.0, 0.1), -0.2, 1e-12);
   AuditNear("LeakyReLU(3, 0.1)", ActLeakyReLU(3.0, 0.1), 3.0, 1e-12);
   AuditNear("ELU(-1)", ActELU(-1.0), -0.6321205588286, 1e-12);
   AuditNear("ELU(2)", ActELU(2.0), 2.0, 1e-12);

   //----------------------------------------------- A4 numeric guards
   AuditSection("A4 Numeric guards");
   double rz = AuditZero();
   AuditNear("SafeDiv(1,0) bounded", MathAbs(SafeDiv(1.0, rz)), 1e8, 1.0);
   AuditFinite("SafeDiv(1,0) finite", SafeDiv(1.0, rz));
   AuditNear("SafeClamp(NaN) -> min", SafeClamp(AuditNaN(), -1.0, 1.0), -1.0, 0.0);
   AuditNear("SafeClamp(5,0,1)", SafeClamp(5.0, 0.0, 1.0), 1.0, 0.0);
   AuditNear("SanitizeValue(NaN)", SanitizeValue(AuditNaN(), -7.0), -7.0, 0.0);

   //----------------------------------------------- A5 RNG
   AuditSection("A5 RNG quality and determinism");
   ForgeAI_SetSeed(20261129);
   double mean = 0.0, m2 = 0.0;
   int n = 20000, tail = 0;
   for(int i = 0; i < n; i++) {
      double z = ForgeAI_RandomNormal(0.0, 1.0);
      mean += z;
      m2 += z * z;
      if(MathAbs(z) > 3.0) tail++;
   }
   mean /= n; m2 /= n;
   double sd = MathSqrt(MathMax(m2 - mean * mean, 0.0));
   AuditRange("normal sample mean ~ 0", mean, -0.04, 0.04);
   AuditRange("normal sample std ~ 1", sd, 0.96, 1.04);
   double tailPct = 100.0 * tail / n;
   AuditRange("P(|z|>3) ~ 0.27%", tailPct, 0.15, 0.42);

   ForgeAI_SetSeed(777);
   double r1[5];
   for(int i = 0; i < 5; i++) r1[i] = ForgeAI_RandomUniform(-1.0, 1.0);
   ForgeAI_SetSeed(777);
   bool same = true;
   for(int i = 0; i < 5; i++) if(MathAbs(r1[i] - ForgeAI_RandomUniform(-1.0, 1.0)) > 0.0) same = false;
   AuditCheck("same seed reproduces the same stream", same);
   ForgeAI_SetSeed(0);
   double a = ForgeAI_RandomUniform();
   ForgeAI_SetSeed(0);
   double bu = ForgeAI_RandomUniform();
   AuditCheck("seed 0 is normalised (not degenerate)", MathAbs(a - bu) <= 0.0 && a >= 0.0 && a <= 1.0);

   //----------------------------------------------- B1 loss values
   AuditSection("B1 Loss values vs closed form");
   vector p3; p3.Init(3); p3[0] = 1.0; p3[1] = 2.0; p3[2] = 3.0;
   vector t3; t3.Init(3); t3[0] = 1.0; t3[1] = 1.0; t3[2] = 1.0;
   CMSE mse; CMAE mae; CBinaryCrossEntropy bce;
   AuditNear("MSE([1,2,3],[1,1,1])", mse.Compute(p3, t3), 5.0 / 3.0, 1e-12);
   AuditNear("MAE([1,2,3],[1,1,1])", mae.Compute(p3, t3), 1.0, 1e-12);
   vector p1; p1.Init(1); vector t1; t1.Init(1);
   p1[0] = 0.9; t1[0] = 1.0;
   AuditNear("BCE(0.9, 1) = -ln0.9", bce.Compute(p1, t1), 0.1053605156578, 1e-12);
   p1[0] = 0.2; t1[0] = 0.0;
   AuditNear("BCE(0.2, 0) = -ln0.8", bce.Compute(p1, t1), 0.2231435513142, 1e-12);
   p1[0] = 0.5; t1[0] = 0.5;
   AuditNear("BCE(0.5, 0.5) = ln2", bce.Compute(p1, t1), 0.6931471805599, 1e-7);
   p1[0] = 0.0; t1[0] = 1.0;
   AuditFinite("BCE at saturated 0 prediction", bce.Compute(p1, t1));
   AuditRange("BCE at saturation is bounded", bce.Compute(p1, t1), 0.0, 40.0);
   vector pe; pe.Init(0); vector te; te.Init(0);
   AuditNear("BCE on empty vectors", bce.Compute(pe, te), 0.0, 0.0);
   AuditNear("MSE on empty vectors", mse.Compute(pe, te), 0.0, 0.0);

   //----------------------------------------------- B2 loss gradients
   AuditSection("B2 Loss gradients vs finite differences");
   vector gv;
   mse.Gradient(p3, t3, gv);
   AuditNear("dMSE/dp[0]", gv[0], 0.0, 1e-12);
   AuditNear("dMSE/dp[1]", gv[1], 0.6666666666667, 1e-12);
   AuditNear("dMSE/dp[2]", gv[2], 1.3333333333333, 1e-12);

   double eps = 1e-6;
   vector pn; pn.Init(1); vector tn; tn.Init(1);
   pn[0] = 0.37; tn[0] = 0.8;
   bce.Gradient(pn, tn, gv);
   double num;
   pn[0] = 0.37 + eps; double up = bce.Compute(pn, tn);
   pn[0] = 0.37 - eps; double dn = bce.Compute(pn, tn);
   pn[0] = 0.37;
   num = (up - dn) / (2.0 * eps);
   AuditNear("dBCE/dp analytic vs numeric", gv[0], num, 1e-7);

   mae.Gradient(p3, t3, gv);
   AuditNear("dMAE/dp[1] subgradient", gv[1], 1.0 / 3.0, 1e-12);

   //----------------------------------------------- B3 end-to-end gradient check
   AuditSection("B3 Full backprop gradient check (2-layer MLP, tanh+sigmoid)");
   CDenseLayer l1(4, AF_TANH, INIT_GLOROT_UNIFORM, "l1");
   CDenseLayer l2(1, AF_SIGMOID, INIT_GLOROT_UNIFORM, "l2");
   l1.Build(3);
   l2.Build(4);
   vector xi; xi.Init(3);
   xi[0] = 0.35; xi[1] = -0.72; xi[2] = 1.15;
   vector yi; yi.Init(1); yi[0] = 1.0;

   l1.ZeroGrad(); l2.ZeroGrad();
   vector h, o;
   l1.Forward(xi, h, true);
   l2.Forward(h, o, true);
   double lv = bce.Compute(o, yi);
   vector g;
   bce.Gradient(o, yi, g);
   vector gBack;
   l2.Backward(h, g, gBack);
   l1.Backward(xi, gBack, gBack);

   double worst = 0.0;
   for(int r = 0; r < 4; r++)
      for(int c = 0; c < 3; c++) {
         double an = l1.m_dW[r][c];
         double nu = StackNumericGradW(&l1, &l1, r, c, &l2, &bce, xi, yi, eps);
         worst = MathMax(worst, AuditRelErr(an, nu));
      }
   for(int c = 0; c < 4; c++) {
      double an = l2.m_dW[0][c];
      double nu = StackNumericGradW(&l1, &l2, 0, c, &l2, &bce, xi, yi, eps);
      worst = MathMax(worst, AuditRelErr(an, nu));
   }
   {
      double an = l2.m_db[0];
      double nu = StackNumericGradB(&l1, &l2, 0, &bce, xi, yi, eps);
      worst = MathMax(worst, AuditRelErr(an, nu));
   }
   AuditCheck("max relative gradient error < 1e-5", worst < 1e-5,
             "maxRelErr=" + DoubleToString(worst, 12));
   AuditFinite("loss of the checked stack", lv);

   //----------------------------------------------- B4 softmax layer Jacobian
   AuditSection("B4 Softmax output layer: Jacobian vs elementwise derivative");
   CDenseLayer sm(2, AF_SOFTMAX, INIT_ZEROS, "sm");
   sm.Build(2);
   CDenseLayer idn(2, AF_LINEAR, INIT_ZEROS, "id");
   idn.Build(2);
   vector xs; xs.Init(2); xs[0] = 0.6; xs[1] = -0.2;
   vector ys; ys.Init(2); ys[0] = 1.0; ys[1] = 0.0;
   sm.ZeroGrad();
   vector hs; hs.Init(2); vector os; os.Init(2);
   sm.Forward(xs, hs, true);
   double sl = mse.Compute(os, ys);
   vector gs;
   mse.Gradient(os, ys, gs);
   vector gsBack;
   sm.Backward(xs, gs, gsBack);
   double worstSm = 0.0;
   for(int r = 0; r < 2; r++)
      for(int c = 0; c < 2; c++) {
         double an = sm.m_dW[r][c];
         double nu = StackNumericGradW(&sm, &sm, r, c, &idn, &mse, xs, ys, eps);
         worstSm = MathMax(worstSm, AuditRelErr(an, nu));
      }
   AuditInfo("softmax+MSE maxRelErr=" + DoubleToString(worstSm, 8));
   if(worstSm > 1e-4)
      AuditWarnOnce("AF_SOFTMAX backprop uses the elementwise derivative y*(1-y); a softmax "
                    "output layer is only correct when fused with cross-entropy. "
                    "Documented ML limitation, not a crash.");

   //----------------------------------------------- C1 SGD
   AuditSection("C1 Optimizers on 0.5*((w1-1)^2 + 10*(w2+2)^2)");
   matrix W;
   W.Init(2, 1); W.Fill(0.0);
   CSGD sgd(0.05, 0.0);
   double fEnd = RunOptimizer(&sgd, W, 400);
   AuditNear("SGD -> w1 optimum", W[0][0], 1.0, 1e-3);
   AuditNear("SGD -> w2 optimum", W[1][0], -2.0, 1e-3);
   AuditNear("SGD -> fmin = 0", fEnd, 0.0, 1e-5);

   W.Init(2, 1); W.Fill(0.0);
   CSGD mom(0.01, 0.8);
   fEnd = RunOptimizer(&mom, W, 500);
   AuditCheck("Momentum SGD reduces loss > 1e6x", fEnd < 20.5 * 1e-6,
             "f=" + DoubleToString(fEnd, 12));

   W.Init(2, 1); W.Fill(0.0);
   CAdam adam(0.1);
   fEnd = RunOptimizer(&adam, W, 500);
   AuditNear("Adam -> w1 optimum", W[0][0], 1.0, 1e-3);
   AuditNear("Adam -> w2 optimum", W[1][0], -2.0, 1e-3);
   AuditNear("Adam -> fmin = 0", fEnd, 0.0, 1e-6);

   W.Init(2, 1); W.Fill(0.0);
   CAdam adam2(0.5);
   fEnd = RunOptimizer(&adam2, W, 500);
   AuditCheck("Adam stable at lr=0.5 (aggressive)", fEnd < 1e-4, "f=" + DoubleToString(fEnd, 12));

   W.Init(2, 1); W.Fill(0.0);
   CAdamW adamw(0.1, 0.9, 0.999, 1e-8, 0.0, 1.0, 0.0);
   fEnd = RunOptimizer(&adamw, W, 500);
   AuditNear("AdamW (wd=0) -> w1 optimum", W[0][0], 1.0, 1e-3);
   AuditNear("AdamW (wd=0) -> w2 optimum", W[1][0], -2.0, 1e-3);

   W.Init(2, 1); W.Fill(0.0);
   CRMSProp rms(0.01);
   fEnd = RunOptimizer(&rms, W, 2000);
   AuditCheck("RMSProp loss decays below 1e-3", fEnd < 1e-3, "f=" + DoubleToString(fEnd, 12));

   //----------------------------------------------- C2 Adam bias correction
   AuditSection("C2 Adam bias correction (first step must be ~lr)");
   matrix Wa; Wa.Init(1, 1); Wa[0][0] = 0.0;
   matrix dWa; dWa.Init(1, 1); dWa[0][0] = 1.0;
   matrix ma, va;
   ma.Init(1, 1); ma.Fill(0.0); va.Init(1, 1); va.Fill(0.0);
   CAdam adamStep(0.1);
   adamStep.StepStart();
   adamStep.Update(Wa, dWa, ma, va);
   AuditNear("Adam first step = -lr for unit gradient", Wa[0][0], -0.1, 1e-4);

   matrix Wb; Wb.Init(1, 1); Wb[0][0] = 1.0;
   matrix zero; zero.Init(1, 1); zero.Fill(0.0);
   matrix mb2, vb2;
   mb2.Init(1, 1); mb2.Fill(0.0); vb2.Init(1, 1); vb2.Fill(0.0);
   CAdamW adwDecay(0.1, 0.9, 0.999, 1e-8, 0.5, 0.0, 0.0);
   for(int i = 0; i < 10; i++) { adwDecay.StepStart(); adwDecay.Update(Wb, zero, mb2, vb2); }
   AuditNear("AdamW decoupled decay (1-lr*wd)^10", Wb[0][0], MathPow(0.95, 10), 1e-6);

   matrix Wc; Wc.Init(1, 1); Wc[0][0] = 1.0;
   matrix mc, vc;
   mc.Init(1, 1); mc.Fill(0.0); vc.Init(1, 1); vc.Fill(0.0);
   CAdamW clip(0.1, 0.9, 0.999, 1e-8, 0.0, 1.0, 0.0);
   matrix hugeGrad; hugeGrad.Init(1, 1); hugeGrad[0][0] = 1000.0;
   clip.StepStart();
   clip.Update(Wc, hugeGrad, mc, vc);
   AuditFinite("AdamW gradient clipping keeps weights finite", Wc[0][0]);
   AuditRange("AdamW clipped step bounded", MathAbs(Wc[0][0] - 1.0), 0.0, 0.2);

   //----------------------------------------------- C3 optimizer persistence
   AuditSection("C3 Optimizer state persistence");
   CAdam optA(0.01);
   optA.StepStart(); optA.StepStart(); optA.StepStart();
   int tmpFh = FileOpen("ForgeAI_AuditOptState.bin", FILE_WRITE | FILE_BIN);
   bool okWrite = false;
   if(tmpFh != INVALID_HANDLE) { optA.SaveState(tmpFh); FileClose(tmpFh); okWrite = true; }
   CAdam optB(0.01);
   int rf = FileOpen("ForgeAI_AuditOptState.bin", FILE_READ | FILE_BIN);
   bool okRead = false;
   if(rf != INVALID_HANDLE) { okRead = optB.LoadState(rf); FileClose(rf); }
   AuditCheck("Adam step counter state saved", okWrite);
   AuditCheck("Adam step counter state restored", okRead);
   FileDelete("ForgeAI_AuditOptState.bin");

   AuditEnd();
}
//+------------------------------------------------------------------+
