//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                    ModelRecommendationEngine.mqh |
//|                                  Copyright 2024, MetaQuotes Ltd. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Ltd."
#property link      "https://www.mql5.com"
#property version   "1.00"

#include "ModelStructures.mqh"
#include "AIProviderManager.mqh"

//+------------------------------------------------------------------+
//| Model scoring structure                                          |
//+------------------------------------------------------------------+
struct ModelScore
{
    string provider;
    string modelId;
    double performanceScore;
    double costScore;
    double reliabilityScore;
    double speedScore;
    double totalScore;
    string reasoning;
};

//+------------------------------------------------------------------+
//| Model recommendation engine class                               |
//+------------------------------------------------------------------+
class ModelRecommendationEngine
{
private:
    AIProviderManager* m_providerManager;
    bool m_initialized;
    bool m_loggingEnabled;
    
    // Scoring weights
    double m_performanceWeight;
    double m_costWeight;
    double m_reliabilityWeight;
    double m_speedWeight;
    
public:
    // Constructor/Destructor
    ModelRecommendationEngine();
    ~ModelRecommendationEngine();
    
    // Initialization
    bool Initialize(AIProviderManager* providerManager);
    void Shutdown();
    
    // Main recommendation methods
    const ModelSelectionResult& GetBestModel(const ModelFilterCriteria &criteria);
    const ModelSelectionResult& GetModelForUseCase(string useCase);
    int GetTopRecommendations(ModelSelectionResult &results[], int maxResults, const ModelFilterCriteria &criteria);
    
    // Model discovery
    int GetAllAvailableModels(ModelDisplayInfo &models[], const ModelFilterCriteria &criteria);
    
    // Scoring configuration
    void SetScoringWeights(double performance, double cost, double reliability, double speed);
    void GetScoringWeights(double &performance, double &cost, double &reliability, double &speed);
    
    // Utility methods
    void SetLogging(bool enabled);
    string GetRecommendationStatistics();
    
private:
    // Scoring methods
    ModelScore CalculateModelScore(const ModelDisplayInfo &model, const ModelFilterCriteria &criteria);
    double CalculatePerformanceScore(const ModelDisplayInfo &model);
    double CalculateCostScore(const ModelDisplayInfo &model);
    double CalculateReliabilityScore(const ModelDisplayInfo &model);
    double CalculateSpeedScore(const ModelDisplayInfo &model);
    
    // Helper methods
    string GenerateScoreReasoning(ModelScore &score);
    void SortModelScores(ModelScore &scores[], int count);
    void LogEvent(string message);
};