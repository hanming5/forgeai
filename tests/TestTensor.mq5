#include <ForgeAI/core/Tensor.mqh>
void OnStart(){
   int pass=0,fail=0;
   CTensor t1(4); t1.Set(0,3.14);
   bool ok1=(MathAbs(t1.Get(0)-3.14)<1e-10&&t1.Size()==4);
   Print("Test 1 [1-D create/set/get]: ",ok1?"PASS":"FAIL"); if(ok1)pass++;else fail++;
   CTensor t2(3,4); t2.Set(1,2,7.0);
   bool ok2=(MathAbs(t2.Get(1,2)-7.0)<1e-10&&t2.Rows()==3&&t2.Cols()==4);
   Print("Test 2 [2-D create/set/get]: ",ok2?"PASS":"FAIL"); if(ok2)pass++;else fail++;
   CTensor t3(3); t3.Fill(2.0); t3.Scale(3.0);
   bool ok3=(MathAbs(t3.Get(0)-6.0)<1e-10&&MathAbs(t3.Get(2)-6.0)<1e-10);
   Print("Test 3 [Fill+Scale]: ",ok3?"PASS":"FAIL"); if(ok3)pass++;else fail++;
   PrintFormat("Results: %d passed, %d failed.",pass,fail);
}
