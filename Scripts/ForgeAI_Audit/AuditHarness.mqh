//+------------------------------------------------------------------+
//|  AuditHarness.mqh — xUnit-style harness for the ForgeAI audit.    |
//|  Every check goes to the Experts journal AND to a text file in    |
//|  MQL5/Files so the result can be read back deterministically.     |
//+------------------------------------------------------------------+
#ifndef FAI_AUDIT_HARNESS_MQH
#define FAI_AUDIT_HARNESS_MQH

int    g_auditPass   = 0;
int    g_auditFail   = 0;
int    g_auditWarn   = 0;
string g_auditSuite  = "";
int    g_auditFile   = INVALID_HANDLE;

void AuditLog(const string s) {
   Print(s);
   if(g_auditFile != INVALID_HANDLE) FileWriteString(g_auditFile, s + "\r\n");
}

void AuditBegin(const string suite) {
   g_auditPass = 0; g_auditFail = 0; g_auditWarn = 0;
   g_auditSuite = suite;
   if(g_auditFile != INVALID_HANDLE) { FileClose(g_auditFile); g_auditFile = INVALID_HANDLE; }
   g_auditFile = FileOpen("ForgeAI_Audit_Log.txt", FILE_WRITE | FILE_TXT | FILE_ANSI);
   AuditLog("==============================================================");
   AuditLog("FORGEAI AUDIT :: " + suite);
   AuditLog("terminal build " + IntegerToString((int)TerminalInfoInteger(TERMINAL_BUILD)) +
            " | x64 | " + TimeToString(TimeLocal(), TIME_DATE | TIME_SECONDS));
   AuditLog("==============================================================");
}

void AuditSection(const string name) {
   AuditLog("--------------------------------------------------------------");
   AuditLog("[SECTION] " + name);
}

bool AuditCheck(const string name, const bool cond, const string detail = "") {
   if(cond) g_auditPass++; else g_auditFail++;
   AuditLog((cond ? "PASS | " : "FAIL | ") + name + (detail == "" ? "" : " | " + detail));
   return cond;
}

bool AuditNear(const string name, const double got, const double want, const double tol) {
   double diff = MathAbs(got - want);
   string detail = "got=" + DoubleToString(got, 12) + " want=" + DoubleToString(want, 12) +
                   " diff=" + DoubleToString(diff, 3) + " tol=" + DoubleToString(tol, 3);
   return AuditCheck(name, diff <= tol, detail);
}

bool AuditRange(const string name, const double got, const double lo, const double hi) {
   string detail = "got=" + DoubleToString(got, 8) + " expected in [" + DoubleToString(lo, 8) +
                   ", " + DoubleToString(hi, 8) + "]";
   return AuditCheck(name, (MathIsValidNumber(got) && got >= lo && got <= hi), detail);
}

bool AuditFinite(const string name, const double got) {
   string detail = "value=" + DoubleToString(got, 12);
   return AuditCheck(name, MathIsValidNumber(got), detail);
}

void AuditInfo(const string msg) { AuditLog("INFO | " + msg); }

void AuditWarnOnce(const string msg) { g_auditWarn++; AuditLog("WARN | " + msg); }

void AuditEnd() {
   string verdict = (g_auditFail == 0) ? "OK" : "DEFECTS";
   string s = "AUDIT SUMMARY [" + g_auditSuite + "] passed=" + IntegerToString(g_auditPass) +
              " failed=" + IntegerToString(g_auditFail) +
              " warnings=" + IntegerToString(g_auditWarn) + " => " + verdict;
   AuditLog("==============================================================");
   AuditLog(s);
   AuditLog("==============================================================");
   if(g_auditFile != INVALID_HANDLE) { FileClose(g_auditFile); g_auditFile = INVALID_HANDLE; }

   //--- Cumulative evidence: one appended line per suite run. Never truncated,
   //--- so the matrix can be handed to a reviewer as a single artifact.
   int matrixFile = FileOpen("ForgeAI_Audit_Matrix.txt", FILE_READ | FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(matrixFile != INVALID_HANDLE)
     {
      FileSeek(matrixFile, 0, SEEK_END);
      FileWriteString(matrixFile, s + " | build " +
                      IntegerToString((int)TerminalInfoInteger(TERMINAL_BUILD)) +
                      " x64 | " + TimeToString(TimeLocal(), TIME_DATE | TIME_SECONDS) + "\r\n");
      FileClose(matrixFile);
     }
}

//--- Utilities -----------------------------------------------------
double AuditRelErr(const double analytic, const double numeric) {
   double denom = MathMax(MathAbs(analytic) + MathAbs(numeric), 1e-12);
   return MathAbs(analytic - numeric) / denom;
}

double AuditSigmoid(const double x) { return 1.0 / (1.0 + MathExp(-x)); }

union AuditBitCast { ulong u; double d; };
double AuditNaN()  { AuditBitCast b; b.u = 0x7FF8000000000000; return b.d; }
double AuditInf()  { AuditBitCast b; b.u = 0x7FF0000000000000; return b.d; }
double AuditZero() { return 0.0; }

#endif
