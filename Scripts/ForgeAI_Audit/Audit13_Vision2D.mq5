//+------------------------------------------------------------------+
//| Audit13_Vision2D.mq5 — Native 2D Vision & CNN Layers Audit       |
//| ForgeAI Deep Learning Framework v0.9.0-rc1                       |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Audit Suite"
#property version   "1.10"

#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

//+------------------------------------------------------------------+
//| Producto escalar manual (evita depender de operadores vector)    |
//+------------------------------------------------------------------+
double SumProd(const vector &a, const vector &b) {
   double s = 0.0;
   ulong n = (a.Size() < b.Size()) ? a.Size() : b.Size();
   for(ulong i = 0; i < n; i++) s += a[i] * b[i];
   return s;
}

//+------------------------------------------------------------------+
//| A. Conv2D SAME: forma y gradiente real contra diferencias finitas|
//+------------------------------------------------------------------+
void RunConv2DGradientCheck() {
   AuditSection("A. Conv2D (SAME, linear) - shape + gradient vs finite differences");
   MathSrand(42);

   int filters = 2, kernelSize = 3, stride = 1;
   int inChannels = 1, inH = 6, inW = 6;
   CConv2DLayer conv(filters, kernelSize, stride, true, ACTIVATION_LINEAR,
                     inChannels, inH, inW, INIT_GLOROT_UNIFORM, "conv2d");

   // Se construye via CSequential para validar tambien el encadenado de Build()
   CSequential probe;
   probe.SetVerbose(false);
   probe.Add(&conv);          // capa no poseida: CSequential no la libera
   probe.Build(inChannels * inH * inW);

   vector in_data; in_data.Init((ulong)(inChannels * inH * inW));
   for(int i = 0; i < inChannels * inH * inW; i++)
      in_data[i] = 0.7 * MathSin((double)i * 0.37) + 0.1;

   vector out_data;
   conv.Forward(in_data, out_data, true);
   int expectedSize = filters * inH * inW; // SAME con stride 1 conserva H,W
   AuditCheck("Conv2D Output shape", out_data.Size() == (ulong)expectedSize,
              "got=" + IntegerToString((int)out_data.Size()) + " want=" + IntegerToString(expectedSize));

   // Gradiente de L = <salida, G> para una G asimetrica
   vector G; G.Init(out_data.Size());
   for(ulong i = 0; i < G.Size(); i++) G[i] = 0.5 + 0.031 * (double)i;

   conv.ZeroGrad();
   vector grad_in;
   conv.Backward(in_data, G, grad_in);

   double eps = 1e-6;

   // Peso interior (kh=1,kw=1 de la primera salida) y peso de esquina
   int probes[2][2] = { {0, 4}, {1, 8} };
   for(int p = 0; p < 2; p++) {
      int pk = probes[p][0];
      int pc = probes[p][1];
      double orig = conv.m_W[pk][pc];

      conv.m_W[pk][pc] = orig + eps;
      vector outP; conv.Forward(in_data, outP, false);
      double lossP = SumProd(outP, G);

      conv.m_W[pk][pc] = orig - eps;
      vector outM; conv.Forward(in_data, outM, false);
      double lossM = SumProd(outM, G);

      conv.m_W[pk][pc] = orig;

      double num = (lossP - lossM) / (2.0 * eps);
      double ana = conv.m_dW[pk][pc];
      double rel = AuditRelErr(ana, num);
      AuditCheck(StringFormat("Conv2D dW[%d][%d] gradient", pk, pc),
                 MathAbs(ana) > 1e-8 && rel < 1e-4,
                 "ana=" + DoubleToString(ana, 8) + " num=" + DoubleToString(num, 8) +
                 " relErr=" + DoubleToString(rel, 8));
   }

   // Sesgo
   double origB = conv.m_b[0];
   conv.m_b[0] = origB + eps;
   vector outBp; conv.Forward(in_data, outBp, false);
   double lossBp = SumProd(outBp, G);
   conv.m_b[0] = origB - eps;
   vector outBm; conv.Forward(in_data, outBm, false);
   double lossBm = SumProd(outBm, G);
   conv.m_b[0] = origB;

   double numB = (lossBp - lossBm) / (2.0 * eps);
   double anaB = conv.m_db[0];
   double relB = AuditRelErr(anaB, numB);
   AuditCheck("Conv2D db[0] gradient", MathAbs(anaB) > 1e-8 && relB < 1e-4,
              "ana=" + DoubleToString(anaB, 8) + " num=" + DoubleToString(numB, 8) +
              " relErr=" + DoubleToString(relB, 8));
}

//+------------------------------------------------------------------+
//| B. Conv2D multicanal + stride 2 + padding VALID                  |
//+------------------------------------------------------------------+
void RunConv2DMultiChannelCheck() {
   AuditSection("B. Conv2D (2 canales, stride 2, VALID) - shape + gradient");

   int channels = 2, inH = 8, inW = 8, filters = 3, k = 3, stride = 2;
   CConv2DLayer conv(filters, k, stride, false, ACTIVATION_LINEAR,
                     channels, inH, inW, INIT_HE_UNIFORM, "conv2d_valid");

   CSequential probe;
   probe.SetVerbose(false);
   probe.Add(&conv);
   probe.Build(channels * inH * inW);

   int outH = (inH - k) / stride + 1;   // 3
   int outW = (inW - k) / stride + 1;   // 3
   int expected = filters * outH * outW;

   vector in_data; in_data.Init((ulong)(channels * inH * inW));
   for(int i = 0; i < channels * inH * inW; i++)
      in_data[i] = MathCos((double)i * 0.21) * 0.9;

   vector out_data;
   conv.Forward(in_data, out_data, false);
   AuditCheck("Conv2D VALID multicanal output shape", out_data.Size() == (ulong)expected,
              "got=" + IntegerToString((int)out_data.Size()) + " want=" + IntegerToString(expected));

   vector G; G.Init(out_data.Size());
   for(ulong i = 0; i < G.Size(); i++) G[i] = -0.4 + 0.017 * (double)i;

   conv.ZeroGrad();
   vector grad_in;
   conv.Backward(in_data, G, grad_in);
   AuditCheck("Conv2D grad_in size matches input", grad_in.Size() == in_data.Size(),
              "got=" + IntegerToString((int)grad_in.Size()));

   double eps = 1e-6;
   int pk = 2, pc = 5;   // peso que toca el segundo canal
   double orig = conv.m_W[pk][pc];

   conv.m_W[pk][pc] = orig + eps;
   vector outP; conv.Forward(in_data, outP, false);
   double lossP = SumProd(outP, G);
   conv.m_W[pk][pc] = orig - eps;
   vector outM; conv.Forward(in_data, outM, false);
   double lossM = SumProd(outM, G);
   conv.m_W[pk][pc] = orig;

   double num = (lossP - lossM) / (2.0 * eps);
   double ana = conv.m_dW[pk][pc];
   double rel = AuditRelErr(ana, num);
   AuditCheck("Conv2D VALID dW[2][5] gradient", MathAbs(ana) > 1e-8 && rel < 1e-4,
              "ana=" + DoubleToString(ana, 8) + " num=" + DoubleToString(num, 8) +
              " relErr=" + DoubleToString(rel, 8));
}

//+------------------------------------------------------------------+
//| C. MaxPool2D: forward, backward y entrada no cuadrada            |
//+------------------------------------------------------------------+
void RunMaxPool2DCheck() {
   AuditSection("C. MaxPool2D - forward, backward y geometria no cuadrada");

   int inC = 1, inH = 4, inW = 4;
   CMaxPool2DLayer pool(2, 2, inC, inH, inW, "maxpool2d");
   pool.Build(inC * inH * inW);

   vector in_data; in_data.Init((ulong)(inC * inH * inW));
   in_data.Fill(0.0);
   in_data[5]  = 2.5; // (1,1)
   in_data[15] = 4.2; // (3,3)

   vector out_data;
   pool.Forward(in_data, out_data, true);
   AuditCheck("MaxPool2D Output shape [1*2*2 = 4]", out_data.Size() == 4,
              "got=" + IntegerToString((int)out_data.Size()));
   AuditCheck("MaxPool2D top-left max is 2.5", MathAbs(out_data[0] - 2.5) < 1e-6,
              "got=" + DoubleToString(out_data[0], 4));
   AuditCheck("MaxPool2D bottom-right max is 4.2", MathAbs(out_data[3] - 4.2) < 1e-6,
              "got=" + DoubleToString(out_data[3], 4));

   vector grad_out; grad_out.Init(4); grad_out.Fill(1.0);
   vector grad_in;
   pool.Backward(in_data, grad_out, grad_in);
   AuditCheck("MaxPool2D GradIn routes 1.0 to index 5", MathAbs(grad_in[5] - 1.0) < 1e-6,
              "got=" + DoubleToString(grad_in[5], 4));
   AuditCheck("MaxPool2D GradIn routes 1.0 to index 15", MathAbs(grad_in[15] - 1.0) < 1e-6,
              "got=" + DoubleToString(grad_in[15], 4));

   CMaxPool2DLayer rect(2, 2, 3, 4, 6, "maxpool2d_rect");
   rect.Build(3 * 4 * 6);
   vector rin; rin.Init((ulong)(3 * 4 * 6)); rin.Fill(0.5);
   vector rout;
   rect.Forward(rin, rout, false);
   AuditCheck("MaxPool2D non-square 3x4x6 -> 3x2x3", rout.Size() == 18,
              "got=" + IntegerToString((int)rout.Size()));
}

//+------------------------------------------------------------------+
//| D. Flatten                                                       |
//+------------------------------------------------------------------+
void RunFlattenCheck() {
   AuditSection("D. Flatten layer");

   CFlattenLayer flatten(2, 4, 4, "flatten");
   CSequential probe;
   probe.SetVerbose(false);
   probe.Add(&flatten);
   probe.Build(2 * 4 * 4);

   vector in_data; in_data.Init(32); in_data.Fill(1.5);
   vector out_data;
   flatten.Forward(in_data, out_data, false);
   AuditCheck("Flatten Output size matches input size", out_data.Size() == 32 && out_data[0] == 1.5,
              "got=" + IntegerToString((int)out_data.Size()));

   vector grad_out; grad_out.Init(32); grad_out.Fill(0.25);
   vector grad_in;
   flatten.Backward(in_data, grad_out, grad_in);
   AuditCheck("Flatten passes gradient unchanged", grad_in.Size() == 32 && MathAbs(grad_in[7] - 0.25) < 1e-12,
              "got=" + DoubleToString(grad_in[7], 4));
}

//+------------------------------------------------------------------+
//| E. Pipeline CNN completo: entrenamiento y persistencia .bin      |
//+------------------------------------------------------------------+
void BuildCNN(CSequential &model) {
   model.SetVerbose(false);
   model.Add(new CConv2DLayer(2, 3, 1, true, ACTIVATION_RELU, 1, 8, 8, INIT_GLOROT_UNIFORM, "conv1"));
   model.Add(new CMaxPool2DLayer(2, 2, 2, 8, 8, "pool1"));
   model.Add(new CFlattenLayer(2, 4, 4, "flat"));
   model.Add(new CDenseLayer(2, ACTIVATION_LINEAR, INIT_GLOROT_UNIFORM, "head"));
   model.Add(new CSoftmaxLayer("softmax"));
   model.Compile(new CAdam(0.02), new CCategoricalCrossEntropy(), new CCategoricalAccuracy());
   model.Build(1 * 8 * 8);
}

void RunSequentialCNNCheck() {
   AuditSection("E. Sequential CNN - shape, entrenamiento y Save/Load");

   CSequential model;
   BuildCNN(model);

   matrix X; X.Init(16, 64);
   matrix y; y.Init(16, 2);
   for(int s = 0; s < 16; s++) {
      bool bright = ((s % 2) == 0);
      for(int i = 0; i < 64; i++) {
         double base = bright ? 0.75 : 0.20;
         X[s][i] = base + 0.05 * MathSin((double)(i + s));
      }
      y[s][0] = bright ? 1.0 : 0.0;
      y[s][1] = bright ? 0.0 : 1.0;
   }

   vector dummy_img = X.Row(0);
   vector prob;
   model.Predict(dummy_img, prob);
   AuditCheck("CNN Sequential output size is 2", prob.Size() == 2,
              "got=" + IntegerToString((int)prob.Size()));
   double sumProb = prob.Sum();
   AuditCheck("Softmax probabilities sum to 1.0", MathAbs(sumProb - 1.0) < 1e-4,
              "sum=" + DoubleToString(sumProb, 6));

   double lossStart = model.EvaluateLoss(X, y);
   model.Fit(X, y, 4, 25, 0.0);
   double lossEnd = model.EvaluateLoss(X, y);
   AuditCheck("CNN training reduces loss", MathIsValidNumber(lossEnd) && lossEnd < lossStart,
              "start=" + DoubleToString(lossStart, 6) + " end=" + DoubleToString(lossEnd, 6));

   // Persistencia binaria con validacion de firma de arquitectura
   string fname = "forgeai_audit13_tmp.bin";
   bool saved = model.Save(fname);

   CSequential clone;
   BuildCNN(clone);
   bool loaded = clone.Load(fname);
   AuditCheck("CNN Save()/Load() round-trip", saved && loaded,
              "saved=" + (saved ? "true" : "false") + " loaded=" + (loaded ? "true" : "false"));

   if(saved && loaded) {
      vector p1, p2;
      model.Predict(dummy_img, p1);
      clone.Predict(dummy_img, p2);
      double maxDiff = 0.0;
      for(ulong i = 0; i < p1.Size() && i < p2.Size(); i++)
         maxDiff = MathMax(maxDiff, MathAbs(p1[i] - p2[i]));
      AuditCheck("Loaded CNN predictions match", maxDiff < 1e-9,
                 "maxDiff=" + DoubleToString(maxDiff, 12));
   }
   FileDelete(fname);
}

//+------------------------------------------------------------------+
//| F. Extractor de grafico a tensor RGB                             |
//+------------------------------------------------------------------+
void RunChartImageExtractorCheck() {
   AuditSection("F. ChartImageExtractor - framebuffer a tensor RGB [0,1]");

   vector img;
   bool ok = CChartImageExtractor::Extract(0, 16, 16, img);
   AuditCheck("Extract() returns true", ok, "ok=" + (ok ? "true" : "false"));
   AuditCheck("Extract() size is 3*16*16 = 768", img.Size() == 768,
              "got=" + IntegerToString((int)img.Size()));

   if(!ok || img.Size() != 768) return;

   double vmin = 1.0, vmax = 0.0;
   for(ulong i = 0; i < img.Size(); i++) {
      vmin = MathMin(vmin, img[i]);
      vmax = MathMax(vmax, img[i]);
   }
   AuditCheck("RGB values normalized to [0,1]", vmin >= 0.0 && vmax <= 1.0,
              "min=" + DoubleToString(vmin, 4) + " max=" + DoubleToString(vmax, 4));
   AuditCheck("Image is not uniform", (vmax - vmin) > 0.01,
              "range=" + DoubleToString(vmax - vmin, 4));
}

//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| G. Conv2D SAME con kernel par (convencion TensorFlow)            |
//+------------------------------------------------------------------+
void RunConv2DEvenKernelCheck() {
   AuditSection("G. Conv2D SAME con kernel par - salida ceil(in/stride)");

   CConv2DLayer conv(1, 2, 1, true, ACTIVATION_LINEAR, 1, 5, 5, INIT_HE_UNIFORM, "conv2d_even");
   CSequential probe;
   probe.SetVerbose(false);
   probe.Add(&conv);
   probe.Build(25);

   vector in_data; in_data.Init(25);
   for(int i = 0; i < 25; i++) in_data[i] = 0.1 * (double)(i + 1);

   vector out_data;
   conv.Forward(in_data, out_data, false);
   AuditCheck("Conv2D SAME k=2 stride=1 -> 5x5", out_data.Size() == 25,
              "got=" + IntegerToString((int)out_data.Size()));

   vector G; G.Init(out_data.Size());
   for(ulong i = 0; i < G.Size(); i++) G[i] = 1.0 + 0.01 * (double)i;
   conv.ZeroGrad();
   vector grad_in;
   conv.Backward(in_data, G, grad_in);

   double eps = 1e-6;
   int pk = 0, pc = 1;
   double orig = conv.m_W[pk][pc];
   conv.m_W[pk][pc] = orig + eps;
   vector op; conv.Forward(in_data, op, false);
   double lp = SumProd(op, G);
   conv.m_W[pk][pc] = orig - eps;
   vector om; conv.Forward(in_data, om, false);
   double lm = SumProd(om, G);
   conv.m_W[pk][pc] = orig;

   double num = (lp - lm) / (2.0 * eps);
   double ana = conv.m_dW[pk][pc];
   double rel = AuditRelErr(ana, num);
   AuditCheck("Conv2D SAME k=2 gradient", MathAbs(ana) > 1e-8 && rel < 1e-4,
              "ana=" + DoubleToString(ana, 8) + " num=" + DoubleToString(num, 8) +
              " relErr=" + DoubleToString(rel, 8));

   CConv2DLayer conv2(2, 2, 2, true, ACTIVATION_LINEAR, 1, 6, 6, INIT_HE_UNIFORM, "conv2d_even_s2");
   CSequential probe2;
   probe2.SetVerbose(false);
   probe2.Add(&conv2);
   probe2.Build(36);

   vector in2; in2.Init(36); in2.Fill(0.3);
   vector out2;
   conv2.Forward(in2, out2, false);
   AuditCheck("Conv2D SAME k=2 stride=2 -> 2x3x3", out2.Size() == 18,
              "got=" + IntegerToString((int)out2.Size()));
}


void OnStart() {
   AuditBegin("ForgeAI Native Vision & 2D CNN Audit Suite");

   RunConv2DGradientCheck();
   RunConv2DMultiChannelCheck();
   RunConv2DEvenKernelCheck();
   RunMaxPool2DCheck();
   RunFlattenCheck();
   RunSequentialCNNCheck();
   RunChartImageExtractorCheck();

   AuditEnd();
}
//+------------------------------------------------------------------+
