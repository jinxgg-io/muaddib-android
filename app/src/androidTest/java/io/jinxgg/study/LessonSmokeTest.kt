package io.jinxgg.study

import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class LessonSmokeTest {
    @get:Rule val ui = createAndroidComposeRule<MainActivity>()

    private fun find(label: String): SemanticsNodeInteraction {
        ui.waitUntil(20_000) {
            ui.onAllNodesWithText(label).fetchSemanticsNodes().isNotEmpty()
        }
        return ui.onNodeWithText(label).performScrollTo().assertIsDisplayed()
    }

    @Test fun firstAnswerSurvivesRecreation() {
        find("Sa fadla")
        find("Listen").assertHasClickAction()
        find("Slow 0.75×").assertHasClickAction()
        find("Continue").performClick()
        find("What does this mean?")
        ui.onNodeWithText("Listen").assertDoesNotExist()
        find("Hello").performClick()
        find("Correct")
        find("Listen").assertHasClickAction()
        ui.activityRule.scenario.recreate()
        find("Correct")
        find("Continue").performClick()
        find("Chivrassha")
    }
}
