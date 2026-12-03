//+------------------------------------------------------------------+
//| Audit06_ConvAndFunctional.mq5 — Conv1D & Functional API Audit    |
//| ForgeAI Deep Learning Framework v0.5.0                           |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Audit Suite"
#property version   "1.00"

#include <ForgeAI/ForgeAI.mqh>
#include "AuditHarness.mqh"

void RunConv1DGradientCheck() {
   AuditSection("A. Conv1D Gradient Check vs Finite Differences");
   MathSrand(42);

   int filters = 2, kernelSize = 3, stride = 1;
   int inSeqLen = 6, inFeatures = 1;
   CConv1DLayer conv(filters, kernelSize, stride, false, ACTIVATION_RELU, inSeqLen, inFeatures, INIT_GLOROT_UNIFORM, "conv1d");
   conv.Build(inSeqLen * inFeatures);

   vector in_data; in_data.Init((ulong)(inSeqLen * inFeatures));
   for(int i = 0; i < inSeqLen * inFeatures; i++) in_data[i] = (double)(i + 1) * 0.2;

   vector out_data;
   conv.Forward(in_data, out_data, true);
   int expectedOutLen = (inSeqLen - kernelSize) / stride + 1;
   AuditCheck("Conv1D Output shape", out_data.Size() == (ulong)(expectedOutLen * filters),
              "got=" + IntegerToString((int)out_data.Size()) + " want=" + IntegerToString(expectedOutLen * filters));

   vector grad_out; grad_out.Init(out_data.Size()); grad_out.Fill(1.0);
   vector grad_in;
   conv.Backward(in_data, grad_out, grad_in);

   // Finite difference check
   double eps = 1e-6;
   double orig_w = conv.m_W[0][0];

   conv.m_W[0][0] = orig_w + eps;
   vector out_plus; conv.Forward(in_data, out_plus, true);
   double loss_plus = out_plus.Sum();

   conv.m_W[0][0] = orig_w - eps;
   vector out_minus; conv.Forward(in_data, out_minus, true);
   double loss_minus = out_minus.Sum();

   conv.m_W[0][0] = orig_w;

   double num_grad = (loss_plus - loss_minus) / (2.0 * eps);
   double ana_grad = conv.m_dW[0][0];

   double rel_err = AuditRelErr(ana_grad, num_grad);
   AuditCheck("Conv1D dW relative error < 1e-4", rel_err < 1e-4,
              "ana=" + DoubleToString(ana_grad, 8) + " num=" + DoubleToString(num_grad, 8) + " relErr=" + DoubleToString(rel_err, 8));
}

void RunMaxPool1DCheck() {
   AuditSection("B. MaxPool1D Forward & Backward Check");

   CMaxPool1DLayer pool(2, 2, 4, 1, "maxpool");
   pool.Build(4 * 1);

   vector in_data; in_data.Init(4);
   in_data[0] = 1.0; in_data[1] = 4.0; // Window 1 -> max 4.0
   in_data[2] = 2.0; in_data[3] = 0.5; // Window 2 -> max 2.0

   vector out_data;
   pool.Forward(in_data, out_data, true);

   AuditCheck("MaxPool1D values", out_data[0] == 4.0 && out_data[1] == 2.0,
              "out[0]=" + DoubleToString(out_data[0], 2) + " out[1]=" + DoubleToString(out_data[1], 2));

   vector grad_out; grad_out.Init(2); grad_out[0] = 0.5; grad_out[1] = 0.8;
   vector grad_in;
   pool.Backward(in_data, grad_out, grad_in);

   AuditCheck("MaxPool1D backprop route to max index", grad_in[1] == 0.5 && grad_in[2] == 0.8 && grad_in[0] == 0.0 && grad_in[3] == 0.0,
              "g[1]=" + DoubleToString(grad_in[1], 2) + " g[2]=" + DoubleToString(grad_in[2], 2));
}

void RunFunctionalModelCheck() {
   AuditSection("C. Functional Model (CModel) Multi-Node DAG Forward/Backward");

   CModel model;

   // Input node 0
   CDenseLayer *inLayer = new CDenseLayer(4, AF_RELU, INIT_GLOROT_UNIFORM, "in_dense");
   int emptyParents[];
   int node0 = model.AddLayer(inLayer, emptyParents);

   // Output node 1 connected to node 0
   CDenseLayer *outLayer = new CDenseLayer(2, AF_SOFTMAX, INIT_GLOROT_UNIFORM, "out_dense");
   int p0[1]; p0[0] = node0;
   int node1 = model.AddLayer(outLayer, p0);

   int inputs[1]; inputs[0] = node0;
   int outputs[1]; outputs[0] = node1;
   model.SetInputNodes(inputs);
   model.SetOutputNodes(outputs);

   int inSizes[1]; inSizes[0] = 4;
   model.Build(inSizes);
   AuditCheck("Functional CModel build", model.IsBuilt(), "layers=" + IntegerToString(model.LayerCount()));

   matrix inMat(1, 4);
   for(int j = 0; j < 4; j++) inMat[0][j] = 0.5;

   matrix outMat;
   model.Forward(inMat, outMat, false);

   double sumProb = outMat[0][0] + outMat[0][1];
   AuditCheck("Functional CModel forward pass & softmax sum", MathAbs(sumProb - 1.0) < 1e-6, "sum=" + DoubleToString(sumProb, 6));

   string fname = "Audit_Functional_Model.bin";
   AuditCheck("SaveWeights binary functional", model.SaveWeights(fname));
   AuditCheck("LoadWeights binary functional", model.LoadWeights(fname));
}

void OnStart() {
   AuditBegin("Audit06_ConvAndFunctional (Conv1D & CModel)");

   RunConv1DGradientCheck();
   RunMaxPool1DCheck();
   RunFunctionalModelCheck();

   AuditEnd();
}
