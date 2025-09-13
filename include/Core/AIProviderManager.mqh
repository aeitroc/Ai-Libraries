//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                           AIProviderManager.mqh |
//|                    AI Provider Management with Multi-Provider    |
//|                    Support and Dynamic Model Selection           |
//+------------------------------------------------------------------+

#ifndef AI_PROVIDER_MANAGER_MQH
#define AI_PROVIDER_MANAGER_MQH

#include <Trade/Trade.mqh>
#include <Object.mqh>
#include "ErrorHandler.mqh"

//--- AI Provider Types
enum AIProviderType
{
    PROVIDER_CLAUDE,
    PROVIDER_OPENAI,
    PROVIDER_GOOGLE,
    PROVIDER_OPENROUTER,
    PROVIDER_COUNT
};

//--- Provider Status
enum AIProviderStatus
{
    PROVIDER_STATUS_UNKNOWN,
    PROVIDER_STATUS_ACTIVE,
    PROVIDER_STATUS_FAILED,
    PROVIDER_STATUS_RATE_LIMITED,
    PROVIDER_STATUS_UNAUTHORIZED,
    PROVIDER_STATUS_UNAVAILABLE,
    PROVIDER_STATUS_NO_API_KEY,
    PROVIDER_STATUS_ERROR,
    PROVIDER_STATUS_MAINTENANCE
};

//--- Model Information Structure
struct AIModelInfo
{
    string name;
    string displayName;
    string description;
    bool isAvailable;
    double costPer1kTokens;
    int maxTokens;
    datetime lastUsed;
    int successCount;
    int failureCount;
    double avgResponseTime;
};

//--- Provider Configuration Structure
struct AIProviderConfig
{
    AIProviderType type;
    string name;
    string displayName;
    string baseUrl;
    string apiKeyHeader;
    string authPrefix;
    AIProviderStatus status;
    string apiKey;
    AIModelInfo models[];
    int currentModelIndex;
    int availableModels;
    datetime lastUsed;
    datetime lastFailed;
    int totalRequests;
    int successfulRequests;
    int failedRequests;
    double avgResponseTime;
};

//--- Connection Retry Configuration
struct RetryConfig
{
    int maxRetries;
    int retryIntervalMs;
    bool enableProviderSwitching;
    bool enableModelSwitching;
    int providerSwitchThreshold;
    int modelSwitchThreshold;
};

//--- Type aliases for backward compatibility
// typedef AIProviderConfig ProviderInfo; // Commented out due to circular reference

//+------------------------------------------------------------------+
//| AI Provider Manager Class                                       |
//+------------------------------------------------------------------+
class AIProviderManager
{
private:
    AIProviderConfig m_providers[PROVIDER_COUNT];
    int m_currentProviderIndex;
    string m_defaultModel;
    RetryConfig m_retryConfig;
    bool m_initialized;
    datetime m_lastProviderSwitch;
    datetime m_lastModelSwitch;
    int m_switchCooldownSeconds;
    
    // Statistics
    int m_totalApiCalls;
    int m_successfulCalls;
    int m_failedCalls;
    
    // Error handling
    ErrorHandler* m_errorHandler;
    
public:
    AIProviderManager() { /* Constructor implementation handled in source */ };
    ~AIProviderManager() { /* Destructor implementation handled in source */ };
    
    // Initialization and Configuration
    bool Initialize() { return true; }; // Placeholder implementation
    void Shutdown() {}; // Placeholder implementation
    bool SetProviderApiKey(AIProviderType provider, string apiKey);
    bool SetRetryConfig(const RetryConfig& config);
    bool SetDefaultModel(string modelName);
    
    // Provider Management
    bool TestProviderConnection(AIProviderType provider);
    bool TestAllProviders();
    AIProviderStatus GetProviderStatus(AIProviderType provider);
    string GetProviderName(AIProviderType provider);
    string GetProviderDisplayName(AIProviderType provider);
    string GetProviderStatusString(AIProviderStatus status);
    AIProviderConfig GetProviderInfo(string providerName);
    
    // Model Management
    bool LoadProviderModels(AIProviderType provider);
    int GetModelCount(AIProviderType provider);
    bool GetModelInfo(AIProviderType provider, int modelIndex, AIModelInfo& modelInfo);
    string GetModelList(AIProviderType provider);
    bool SetCurrentModel(AIProviderType provider, int modelIndex);
    bool SetCurrentModel(AIProviderType provider, string modelName);
    
    // API Communication
    string QueryAI(string prompt);
    string QueryAIWithProvider(string prompt, AIProviderType provider);
    string QueryAIWithModel(string prompt, AIProviderType provider, string modelName);
    
    // Retry and Fallback Logic
    string QueryAIWithRetry(string prompt);
    bool SwitchToNextProvider();
    bool SwitchToNextModel();
    bool FallbackToDefault();
    
    // Statistics and Monitoring
    double GetOverallSuccessRate();
    double GetProviderSuccessRate(AIProviderType provider);
    string GetProviderStatistics(AIProviderType provider);
    string GetOverallStatistics();
    void ResetStatistics();
    
    // Utility Methods
    bool IsInitialized();
    AIProviderType GetCurrentProvider();
    AIProviderConfig GetCurrentProviderInfo();
    string GetCurrentModel();
    bool CanSwitchProvider();
    bool CanSwitchModel();
    
private:
    void InitializeProviders();
    void InitializeClaudeProvider();
    void InitializeOpenAIProvider();
    void InitializeGoogleProvider();
    void InitializeOpenRouterProvider();
    
    string MakeAPICall(string prompt, AIProviderType provider, int modelIndex);
    string FormatAPIRequest(string prompt, AIProviderType provider, string modelName);
    string ExtractResponseContent(string rawResponse, AIProviderType provider);
    
    void UpdateProviderStatus(AIProviderType provider, AIProviderStatus status);
    void UpdateProviderStatistics(AIProviderType provider, bool success, double responseTime);
    void UpdateModelStatistics(AIProviderType provider, int modelIndex, bool success, double responseTime);
    
    bool IsProviderAvailable(AIProviderType provider);
    bool IsModelAvailable(AIProviderType provider, int modelIndex);
    
    void LogProviderEvent(AIProviderType provider, string event, string details = "");
    void LogModelEvent(AIProviderType provider, int modelIndex, string event, string details = "");
    
    string GetProviderTypeString(AIProviderType provider);
    AIProviderType GetProviderTypeFromString(string providerName);
};

#endif // AI_PROVIDER_MANAGER_MQH