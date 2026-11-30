#ifndef FORGEAI_MATRIXOPS_MQH
#define FORGEAI_MATRIXOPS_MQH
//+------------------------------------------------------------------+
//|  MatrixOps.mqh — matrix-vector ops for forward/backprop          |
//+------------------------------------------------------------------+
void MatVecMul(const double &W[], const double &x[], const double &b[],
               double &z[], int units, int features) {
   ArrayResize(z,units);
   for(int i=0;i<units;i++) {
      z[i]=b[i]; for(int j=0;j<features;j++) z[i]+=W[i*features+j]*x[j];
   }
}
void MatTVecMul(const double &W[], const double &grad_z[], double &grad_x[], int units, int features) {
   ArrayResize(grad_x,features); ArrayInitialize(grad_x,0.0);
   for(int j=0;j<features;j++) for(int i=0;i<units;i++) grad_x[j]+=W[i*features+j]*grad_z[i];
}
void OuterAdd(const double &grad_z[], const double &x[], double &grad_W[], int units, int features) {
   for(int i=0;i<units;i++) for(int j=0;j<features;j++) grad_W[i*features+j]+=grad_z[i]*x[j];
}

#endif
