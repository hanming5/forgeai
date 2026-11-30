//+------------------------------------------------------------------+
//|  TestActivations.mq5 — Test native vector activation mappings   |
//+------------------------------------------------------------------+
#include <ForgeAI/core/Activations.mqh>

void OnStart(){
   int pass=0,fail=0;
   
   // Test ReLU activation via native vector
   vector v = {-2.0, 0.0, 2.0};
   vector r;
   v.Activation(r, ACTIVATION_RELU);
   bool ok1 = (r[0] == 0.0 && r[1] == 0.0 && MathAbs(r[2] - 2.0) < 1e-10);
   Print("Test ReLU: ", ok1 ? "PASS" : "FAIL"); if(ok1) pass++; else fail++;
   
   // Test Sigmoid activation via native vector
   vector s;
   v.Activation(s, ACTIVATION_SIGMOID);
   bool ok2 = (s[0] > 0.0 && s[0] < 0.5 && MathAbs(s[1] - 0.5) < 1e-10 && s[2] > 0.5);
   Print("Test Sigmoid: ", ok2 ? "PASS" : "FAIL"); if(ok2) pass++; else fail++;
   
   // Test ReLU derivative via native vector
   vector vd = {-1.0, 1.0};
   vector deriv;
   vd.Derivative(deriv, ACTIVATION_RELU);
   bool ok3 = (deriv[0] == 0.0 && deriv[1] == 1.0);
   Print("Test ReLU derivative: ", ok3 ? "PASS" : "FAIL"); if(ok3) pass++; else fail++;
   
   PrintFormat("Results: %d passed, %d failed.", pass, fail);
}
