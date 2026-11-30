#ifndef FORGEAI_TENSOR_MQH
#define FORGEAI_TENSOR_MQH
//+------------------------------------------------------------------+
//|  Tensor.mqh — N-dimensional array with shape tracking            |
//|  Todas las operaciones validan indices y tamanos: un tensor      |
//|  mal dimensionado devuelve 0.0 en lugar de abortar el programa.  |
//+------------------------------------------------------------------+
class CTensor {
private:
   double   m_data[];
   int      m_shape[];
   int      m_ndim;
   int      m_size;
public:
   CTensor() : m_ndim(0), m_size(0) {}
   CTensor(int size) {
      m_ndim=1; m_size=(size>0)?size:0;
      ArrayResize(m_shape,1); m_shape[0]=m_size;
      ArrayResize(m_data,m_size); ArrayInitialize(m_data,0.0);
   }
   CTensor(int rows, int cols) {
      int r=(rows>0)?rows:0, c=(cols>0)?cols:0;
      m_ndim=2; m_size=r*c;
      ArrayResize(m_shape,2); m_shape[0]=r; m_shape[1]=c;
      ArrayResize(m_data,m_size); ArrayInitialize(m_data,0.0);
   }
   double Get(int i) const {
      if(i<0 || i>=m_size) return 0.0;
      return m_data[i];
   }
   void   Set(int i, double v) {
      if(i<0 || i>=m_size) return;
      m_data[i]=v;
   }
   double Get(int r, int c) const {
      if(m_ndim<2 || r<0 || c<0 || r>=m_shape[0] || c>=m_shape[1]) return 0.0;
      return m_data[r*m_shape[1]+c];
   }
   void   Set(int r, int c, double v) {
      if(m_ndim<2 || r<0 || c<0 || r>=m_shape[0] || c>=m_shape[1]) return;
      m_data[r*m_shape[1]+c]=v;
   }
   int    Size() const { return m_size; }
   int    Rows() const { return (m_ndim>=2)?m_shape[0]:1; }
   int    Cols() const { return (m_ndim>=2)?m_shape[1]:m_size; }
   int    NDim() const { return m_ndim; }
   void   Fill(double v) { ArrayInitialize(m_data,v); }

   // Copia sin reasignar memoria (mismo tamano)
   bool   CopyFrom(const CTensor &other) {
      if(other.Size()!=m_size) return false;
      for(int i=0;i<m_size;i++) m_data[i]=other.Get(i);
      return true;
   }

   // Rellena desde un array plano; falla si el origen no alcanza
   bool   FromArray(const double &src[], int offset=0) {
      if(offset<0 || ArraySize(src)<offset+m_size) return false;
      for(int i=0;i<m_size;i++) m_data[i]=src[offset+i];
      return true;
   }
   void   ToArray(double &dst[]) const {
      ArrayResize(dst,m_size);
      for(int i=0;i<m_size;i++) dst[i]=m_data[i];
   }
   // Suma elemento a elemento; ignora tensores de distinto tamano
   bool   Add(const CTensor *other) {
      if(other==NULL || other.Size()!=m_size) return false;
      for(int i=0;i<m_size;i++) m_data[i]+=other.Get(i);
      return true;
   }
   void   Scale(double factor) {
      for(int i=0;i<m_size;i++) m_data[i]*=factor;
   }
   double Sum() const {
      double s=0.0;
      for(int i=0;i<m_size;i++) s+=m_data[i];
      return s;
   }
   double Mean() const { return (m_size>0)?Sum()/(double)m_size:0.0; }
};

#endif
