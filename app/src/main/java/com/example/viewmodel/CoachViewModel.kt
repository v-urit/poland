package com.example.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.curriculum.CurriculumRepository
import com.example.data.model.CoachMessage
import com.example.data.model.CoachScenario
import com.example.data.model.Exercise
import com.example.data.remote.AiRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class CoachUiState(
    val selectedScenario: CoachScenario = CurriculumRepository.coachScenarios.first(),
    val messages: List<CoachMessage> = emptyList(),
    val isSending: Boolean = false,
    val isGeneratingPractice: Boolean = false,
    val practiceNotice: String? = null
)

class CoachViewModel(private val aiRepository: AiRepository) : ViewModel() {

    private val _uiState = MutableStateFlow(CoachUiState())
    val uiState: StateFlow<CoachUiState> = _uiState.asStateFlow()

    private var lastCourseId: String = ""

    fun ensureScenarioInitialized(courseId: String) {
        if (lastCourseId == courseId && _uiState.value.messages.isNotEmpty()) return
        lastCourseId = courseId
        val scenario = _uiState.value.selectedScenario
        val starter = scenario.starterByCourse[courseId]
            ?: scenario.starterByCourse["en"].orEmpty()
        _uiState.update {
            it.copy(
                messages = listOf(
                    CoachMessage(
                        id = "starter_${scenario.id}_$courseId",
                        fromUser = false,
                        text = starter
                    )
                )
            )
        }
    }

    fun selectScenario(scenario: CoachScenario, courseId: String) {
        lastCourseId = courseId
        val starter = scenario.starterByCourse[courseId]
            ?: scenario.starterByCourse["en"].orEmpty()
        _uiState.value = CoachUiState(
            selectedScenario = scenario,
            messages = listOf(
                CoachMessage(
                    id = "starter_${scenario.id}_${System.currentTimeMillis()}",
                    fromUser = false,
                    text = starter
                )
            )
        )
    }

    fun sendMessage(userText: String, courseId: String, courseNameFa: String) {
        val clean = userText.trim()
        if (clean.isBlank() || _uiState.value.isSending) return
        val userMsg = CoachMessage(
            id = "u_${System.currentTimeMillis()}",
            fromUser = true,
            text = clean
        )
        val historySnapshot = _uiState.value.messages.takeLast(6).joinToString("\n") {
            (if (it.fromUser) "User: " else "Panda: ") + it.text
        }
        val scenarioTitle = _uiState.value.selectedScenario.titleFa

        _uiState.update {
            it.copy(
                messages = it.messages + userMsg,
                isSending = true
            )
        }

        viewModelScope.launch {
            val result = aiRepository.sendRoleplayMessage(
                targetLanguageFa = courseNameFa,
                courseId = courseId,
                scenarioTitleFa = scenarioTitle,
                history = historySnapshot,
                userMessage = clean
            )
            _uiState.update {
                it.copy(
                    isSending = false,
                    messages = it.messages + CoachMessage(
                        id = "p_${System.currentTimeMillis()}",
                        fromUser = false,
                        text = result.text,
                        isSampleNotice = !result.fromLiveVps
                    )
                )
            }
        }
    }

    fun generatePractice(
        courseId: String,
        courseNameFa: String,
        topic: String,
        levelFa: String,
        onReady: (String, List<Exercise>) -> Unit
    ) {
        val cleanTopic = topic.trim().ifBlank { "مکالمه روزمره" }
        _uiState.update { it.copy(isGeneratingPractice = true, practiceNotice = null) }
        viewModelScope.launch {
            val res = aiRepository.generateCustomPractice(
                targetLanguageFa = courseNameFa,
                courseId = courseId,
                topic = cleanTopic,
                levelFa = levelFa
            )
            _uiState.update {
                it.copy(
                    isGeneratingPractice = false,
                    practiceNotice = res.notice
                )
            }
            if (res.exercises.isNotEmpty()) {
                onReady("تمرین هوشمند پاندا: $cleanTopic", res.exercises)
            }
        }
    }
}
