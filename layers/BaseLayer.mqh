//+------------------------------------------------------------------+
//|  BaseLayer.mqh — abstract base class for all ForgeAI layers      |
//+------------------------------------------------------------------+
#ifndef FORGEAI_BASELAYER_MQH
#define FORGEAI_BASELAYER_MQH
#include "../optimizers/BaseOptimizer.mqh"

enum ENUM_CLIP_MODE {
   CLIP_NONE     = 0,
   CLIP_BY_VALUE = 1,
   CLIP_BY_NORM  = 2
};

class CBaseLayer {
protected:
   string m_name;
   bool   m_trainable;
   bool   m_built;
public:
   CBaseLayer(string name="layer") : m_name(name), m_trainable(true), m_built(false) {}
   virtual ~CBaseLayer() {}

   virtual void Build(int inputSize) = 0;
   virtual void Forward(const vector &in_data, vector &out_data, bool training=false) = 0;
   virtual void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) = 0;
   virtual void UpdateWeights(CBaseOptimizer *opt) = 0;
   virtual void ZeroGrad() = 0;
   virtual int  OutputSize() const = 0;
   virtual int  InputSize()  const { return 0; }

   // Gradient clipping support (v0.6.0)
   virtual void   ClipGradValue(double maxVal) {}
   virtual double CalculateGradNormSq() { return 0.0; }
   virtual void   ApplyGradScale(double scale) {}

   // Descripcion de la forma de la capa: se guarda en el archivo y se valida al cargar
   virtual string Signature() const { return m_name; }

   // Pesos
   virtual void SaveWeights(int fileHandle) const = 0;
   virtual bool LoadWeights(int fileHandle) = 0;       // false = archivo corrupto/incompleto

   // Estado del optimizador (momentos m, v)
   virtual void SaveState(int fileHandle) const {}
   virtual bool LoadState(int fileHandle) { return true; }

   string Name()         const { return m_name; }
   bool   IsTrainable()  const { return m_trainable; }
   void   SetTrainable(bool t) { m_trainable = t; }
};

#endif
