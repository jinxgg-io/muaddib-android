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
        find("Practise speaking").performClick()
        find("Record").assertHasClickAction()
        find("Download audio").assertHasClickAction()
        find("From memory").performClick()
        ui.onNodeWithText("Chivrassha").assertDoesNotExist()
        find("Reveal phrase").performClick()
        find("Chivrassha")
        find("Next phrase").performClick()
        find("Reveal phrase").performClick()
        find("Ru cheshah")
        ui.onNodeWithText("Today").performClick()
        find("Chivrassha")
        ui.onNodeWithText("Dictionary").performClick()
        ui.onNode(hasSetTextAction()).performTextInput("water")
        find("ekkeri").performClick()
        find("Open source PDF ↗").assertHasClickAction()
        find("Bookmark").performClick()
        find("Remove bookmark").assertIsDisplayed()
        ui.onNodeWithContentDescription("Clear").performScrollTo().assertIsDisplayed().performClick()
        ui.onNode(hasSetTextAction()).assertIsDisplayed()
        find("Books").performClick()
        find("All six novels    ▾").performClick()
        ui.onNodeWithText("3 · Children of Dune").performClick()
        find("Show source notes").performClick()
        find("EPUB · ISBN 9781440630514")
        find("Hide source notes").performClick()
        find("Ghanima").performClick()
        find("Publisher sample · 3 ↗").assertHasClickAction()
        ui.onNodeWithText("Listen").assertDoesNotExist()
        find("Bookmark").performClick()
        find("Remove bookmark").assertIsDisplayed()
        ui.onNodeWithText("Learn").performClick()
        find("Dialogue").performClick()
        find("Give directions")
        find("Grammar").performClick()
        find("Who is speaking?")
        ui.onAllNodesWithText("Compare forms")[0].performScrollTo().performClick()
        find("ne  ·  I")
        ui.onAllNodesWithText("Begin")[0].performScrollTo().performClick()
        ui.onNodeWithText("Switch").performClick()
        find("ne")
        ui.onNodeWithText("Listen").assertDoesNotExist()
        ui.onNodeWithText("Practise speaking").assertDoesNotExist()
        ui.onNodeWithText("Learn").performClick()
        find("Build").performClick()
        find("Forms").performClick()
        find("Change the speaker")
        find("Sentences").performClick()
        find("One listener or many")
        ui.onAllNodesWithText("Begin")[0].performScrollTo().performClick()
        find("____ omiith")
        for (word in listOf("she", "kaah", "mem")) {
            find(word).performClick()
            find("Missing word · $word")
            find("Correct")
            find("Continue").performClick()
        }
        find("kaah").performClick()
        find("Check order").assertIsNotEnabled()
        find("omiith").performClick()
        find("Check order").performClick()
        find("Correct")
    }
}
