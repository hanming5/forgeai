//+------------------------------------------------------------------+
//|                                              DatabaseManager.mqh |
//|                         ForgeAI Deep Learning Framework for MQL5 |
//+------------------------------------------------------------------+
#property copyright "ForgeAI"
#property strict // MQL4 legacy: ignorado por el compilador de MQL5


//+------------------------------------------------------------------+
//| CDatabaseManager: Handles SQLite persistence for the framework   |
//+------------------------------------------------------------------+
class CDatabaseManager {
private:
   int               m_db;
   string            m_filename;
   
   bool              Execute(string sql);
   string            Esc(string v) { StringReplace(v, "'", "''"); return v; }

public:
                     CDatabaseManager();
                    ~CDatabaseManager();
   
   bool              Init(string filename);
   void              Close();
   
   //--- Trade Memory & Intelligence
   bool              LogTrade(ulong ticket, string symbol, double entry_conf, double price);
   bool              UpdateTradeResult(ulong ticket, double profit, double exit_conf);
   
   //--- Generic State Persistence (Key-Value)
   bool              SaveState(string key, double value);
   bool              LoadState(string key, double &value);
   
   //--- Metrics & Analytics
   double            GetAvgConfidence(string symbol, bool winners_only);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CDatabaseManager::CDatabaseManager() : m_db(INVALID_HANDLE) {}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CDatabaseManager::~CDatabaseManager() { Close(); }

//+------------------------------------------------------------------+
//| Initialize and Create Tables                                     |
//+------------------------------------------------------------------+
bool CDatabaseManager::Init(string filename) {
   if(filename == "" || filename == NULL) { Print("[ForgeAI] DB Error: nombre de archivo vacio."); return false; }
   m_filename = filename;
   m_db = DatabaseOpen(m_filename, DATABASE_OPEN_READWRITE | DATABASE_OPEN_CREATE | DATABASE_OPEN_COMMON);
   
   if(m_db == INVALID_HANDLE) {
      Print("[ForgeAI] DB Error: Failed to open database ", m_filename, ". Error: ", GetLastError());
      return false;
   }
   
   // Table: Trade Memory
   Execute("CREATE TABLE IF NOT EXISTS TradeMemory ("
           "Ticket INTEGER PRIMARY KEY,"
           "Symbol TEXT,"
           "EntryTime DATETIME DEFAULT CURRENT_TIMESTAMP,"
           "EntryConf REAL,"
           "EntryPrice REAL,"
           "Profit REAL DEFAULT 0,"
           "ExitConf REAL DEFAULT 0,"
           "Status INTEGER DEFAULT 0);"); // 0: Open, 1: Closed
           
   // Table: Generic State
   Execute("CREATE TABLE IF NOT EXISTS AgentState ("
           "Key TEXT PRIMARY KEY,"
           "Value REAL,"
           "UpdatedAt DATETIME DEFAULT CURRENT_TIMESTAMP);");

   return true;
}

//+------------------------------------------------------------------+
//| Close Database                                                   |
//+------------------------------------------------------------------+
void CDatabaseManager::Close() {
   if(m_db != INVALID_HANDLE) {
      DatabaseClose(m_db);
      m_db = INVALID_HANDLE;
   }
}

//+------------------------------------------------------------------+
//| Execute SQL Command                                              |
//+------------------------------------------------------------------+
bool CDatabaseManager::Execute(string sql) {
   if(m_db == INVALID_HANDLE) return false;
   if(!DatabaseExecute(m_db, sql)) {
      Print("[ForgeAI] SQL Error: ", GetLastError(), " in query: ", sql);
      return false;
   }
   return true;
}

//+------------------------------------------------------------------+
//| Log Trade Entry                                                  |
//+------------------------------------------------------------------+
bool CDatabaseManager::LogTrade(ulong ticket, string symbol, double entry_conf, double price) {
   string sql = StringFormat("INSERT OR REPLACE INTO TradeMemory (Ticket, Symbol, EntryConf, EntryPrice, Status) "
                             "VALUES (%I64u, '%s', %.4f, %.5f, 0);", ticket, Esc(symbol), entry_conf, price);
   return Execute(sql);
}

//+------------------------------------------------------------------+
//| Update Trade Result                                              |
//+------------------------------------------------------------------+
bool CDatabaseManager::UpdateTradeResult(ulong ticket, double profit, double exit_conf) {
   string sql = StringFormat("UPDATE TradeMemory SET Profit = %.2f, ExitConf = %.4f, Status = 1 "
                             "WHERE Ticket = %I64u;", profit, exit_conf, ticket);
   return Execute(sql);
}

//+------------------------------------------------------------------+
//| Save Key-Value State                                             |
//+------------------------------------------------------------------+
bool CDatabaseManager::SaveState(string key, double value) {
   string sql = StringFormat("INSERT OR REPLACE INTO AgentState (Key, Value, UpdatedAt) "
                             "VALUES ('%s', %.6f, CURRENT_TIMESTAMP);", Esc(key), value);
   return Execute(sql);
}

//+------------------------------------------------------------------+
//| Load Key-Value State                                             |
//+------------------------------------------------------------------+
bool CDatabaseManager::LoadState(string key, double &value) {
   if(m_db == INVALID_HANDLE) return false;
   string sql = StringFormat("SELECT Value FROM AgentState WHERE Key = '%s';", Esc(key));
   int request = DatabasePrepare(m_db, sql);
   if(request == INVALID_HANDLE) return false;
   
   bool res = false;
   if(DatabaseRead(request)) {
      DatabaseColumnDouble(request, 0, value);
      res = true;
   }
   
   DatabaseFinalize(request);
   return res;
}

//+------------------------------------------------------------------+
//| Get Analytics: Average Confidence                                |
//+------------------------------------------------------------------+
double CDatabaseManager::GetAvgConfidence(string symbol, bool winners_only) {
   if(m_db == INVALID_HANDLE) return 0;
   string filter = winners_only ? " AND Profit > 0" : "";
   string sql = StringFormat("SELECT AVG(EntryConf) FROM TradeMemory WHERE Symbol = '%s'%s;", Esc(symbol), filter);
   
   int request = DatabasePrepare(m_db, sql);
   if(request == INVALID_HANDLE) return 0;
   
   double avg = 0;
   if(DatabaseRead(request)) DatabaseColumnDouble(request, 0, avg);
   
   DatabaseFinalize(request);
   return avg;
}
