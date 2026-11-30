//+------------------------------------------------------------------+
//|  Serialization.mqh — helpers de lectura/escritura de matrices    |
//|  Operan sobre archivo (handle) o sobre el flujo en memoria       |
//|  (g_fai) segun este activo; ver SecureIO.mqh.                    |
//+------------------------------------------------------------------+
#ifndef FORGEAI_SERIALIZATION_MQH
#define FORGEAI_SERIALIZATION_MQH
#include "SecureIO.mqh"

bool FAI_WriteMatrix(const int fh, const matrix &m) {
   ulong rows = m.Rows(), cols = m.Cols();
   int n = (int)(rows * cols);
   double a[];
   ArrayResize(a, n);
   for(ulong r = 0; r < rows; r++)
      for(ulong c = 0; c < cols; c++) a[(int)(r * cols + c)] = m[r][c];
   return FAI_WriteDoubles(fh, a, n);
}

bool FAI_WriteVector(const int fh, const vector &v) {
   int n = (int)v.Size();
   double a[];
   ArrayResize(a, n);
   for(int i = 0; i < n; i++) a[i] = v[i];
   return FAI_WriteDoubles(fh, a, n);
}

// Lee rows*cols doubles; falla si faltan datos o hay NaN/Inf
bool FAI_ReadMatrix(const int fh, matrix &m, const ulong rows, const ulong cols) {
   int n = (int)(rows * cols);
   double a[];
   if(!FAI_ReadDoubles(fh, a, n)) return false;
   for(int i = 0; i < n; i++) if(!MathIsValidNumber(a[i])) return false;
   matrix t;
   t.Init(rows, cols);
   for(ulong r = 0; r < rows; r++)
      for(ulong c = 0; c < cols; c++) t[r][c] = a[(int)(r * cols + c)];
   m = t;
   return true;
}

bool FAI_ReadVector(const int fh, vector &v, const ulong n) {
   double a[];
   if(!FAI_ReadDoubles(fh, a, (int)n)) return false;
   for(int i = 0; i < (int)n; i++) if(!MathIsValidNumber(a[i])) return false;
   vector t;
   t.Init(n);
   for(ulong i = 0; i < n; i++) t[i] = a[(int)i];
   v = t;
   return true;
}

#endif
