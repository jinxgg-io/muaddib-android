package io.jinxgg.study

import android.os.Bundle
import androidx.activity.*
import androidx.activity.compose.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.List as ListIcon
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.platform.LocalContext
import android.widget.Toast
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.*
import kotlinx.coroutines.delay
import java.time.LocalDate

class MainActivity : ComponentActivity() {
    private val voice by lazy { Pronunciation(applicationContext,model.course) }
    override fun onPause() {
        voice.leave()
        super.onPause()
    }
    override fun onDestroy() {
        voice.close()
        super.onDestroy()
    }


    private val model by viewModels<StudyModel>()
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT)
        )
        setContent {
            MaterialTheme(colorScheme = Palette) {
                val state by model.state.collectAsState()
                CompositionLocalProvider(LocalVoice provides voice) {
                    state?.let { Guide(model.course, it, model::update) }
                }
            }
        }
    }
}

@Composable
fun Guide(course: Course, study: Study, update: (Study) -> Unit) {
    var page by rememberSaveable { mutableIntStateOf(0) }
    var track by rememberSaveable { mutableStateOf(tracks.first()) }
    var branch by rememberSaveable { mutableStateOf("Sentences") }
    var showStats by rememberSaveable { mutableStateOf(false) }
    var tutor by rememberSaveable { mutableStateOf("") }
    var talk by rememberSaveable { mutableStateOf(false) }
    var article by rememberSaveable { mutableStateOf(false) }
    var source by rememberSaveable { mutableStateOf<String?>(null) }
    var today by remember { mutableLongStateOf(LocalDate.now().toEpochDay()) }
    LaunchedEffect(Unit) { while (true) { today = LocalDate.now().toEpochDay(); delay(30000) } }
    val due = study.due(course,today)
    val r = study.run
    var phrase by rememberSaveable { mutableIntStateOf(0) }
    var word by rememberSaveable { mutableStateOf<String?>(null) }
    fun speak(id: String) {
        if (id !in course.practice) return
        val i = course.spoken.indexOfFirst { it.id == id }
        if (i >= 0) phrase = i
        word = if (i < 0) id else null
        page = 4
    }
    val tabs = listOf("Today","Learn","Review","Dictionary","Speak")
    val icons = listOf(Icons.Default.Home,Icons.AutoMirrored.Filled.ListIcon,Icons.Default.Refresh,Icons.Default.Search,Icons.Default.PlayArrow)
    val uri = LocalUriHandler.current
    val context = LocalContext.current
    fun link(url: String) {
        try {
            uri.openUri(url)
        } catch (_: IllegalArgumentException) {
            Toast.makeText(context,"No browser available",Toast.LENGTH_SHORT).show()
        }
    }
    var pending by rememberSaveable { mutableStateOf<Int?>(null) }
    fun begin(n: Int) {
        update(study.start(course,n,today))
        pending = null
        article = false
        page = 0
    }
    fun open(n: Int) {
        if (r?.step != null && r.lesson == n) page = 0
        else if (r?.step != null && (r.index > 0 || r.draft.isNotEmpty() || r.correct != null)) pending = n
        else begin(n)
    }
    BackHandler(enabled = article || talk || tutor.isNotEmpty() || page != 0) {
        when {
            article -> article = false
            tutor.startsWith("trip/") -> tutor = "trips"
            tutor.isNotEmpty() -> tutor = if (tutor == "hub") "" else "hub"
            talk -> talk = false
            else -> page = 0
        }
    }
    Scaffold(
        bottomBar = {
            NavigationBar(containerColor = SurfaceInk) {
                listOf(0,1,4,2,3).forEach { index ->
                    val name = tabs[index]
                    NavigationBarItem(selected = page == index && !article, onClick = {
                        talk = false
                        tutor = ""
                        page = index
                        article = false
                    }, icon = { Icon(icons[index],null) }, label = { Text(name,fontSize = 10.sp, maxLines = 1) },
                        colors = NavigationBarItemDefaults.colors(indicatorColor = Sand,selectedIconColor = Night))
                }
            }
        }
    ) { padding ->
        Box(Modifier.fillMaxSize().padding(padding).imePadding(),contentAlignment = Alignment.TopCenter) {
            val turn = when (tutor) {
                "plan" -> study.coach.plan?.index
                "chat" -> study.coach.active?.node
                else -> study.coach.trails.games[tutor.removePrefix("trip/")]?.node
            }
            key(page,article,talk,tutor,turn,showStats,if (talk) study.journey.active?.turns?.size to study.journey.active?.index else null,if (page == 0) r?.index else null, r?.lesson) {
                val scroll = rememberScrollState()
                Column(Modifier.widthIn(max = 600.dp).fillMaxWidth().verticalScroll(scroll)
                    .padding(horizontal = 20.dp).padding(bottom = 24.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically) {
                        Wordmark(Modifier.weight(1f, fill = false))
                        TextButton({ article = !article }) { Text(if (article) "Close" else "Explore  ↗") }
                    }
                    if (page == 0 && !article && tutor.isEmpty()) {
                        Choice("Daily plan") { tutor = "hub" }
                    }
                    when {
                        article -> {
                            Dunes()
                            Label("Film dialogue   /   01")
                            Heading("What’s in a name?")
                            Panel {
                                Text("Charra, e Mwaddib.",color = Sand,fontSize = 23.sp)
                                Text("Yes, Muad’Dib. Listen for Charra, the word for yes, then the short e used to address someone. The dialogue notes gloss Mwaddib as desert mouse.")
                                Listen(DialogueClip)
                                Text("Production reference · Stilgar, line 157",color = Mist)
                                TextButton({ link("https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf#page=52") }) { Text("See page 52 ↗") }
                            }
                            Panel {
                                Label("Film, novels and lore")
                                Text("Lessons use the film language documented by David J. Peterson and Jessie Sams. Frank Herbert’s glossary describes Chakobsa as a hunting language. Words in the original novels or later books need separate evidence before we use them in a film lesson.")
                                TextButton({ link("https://dedalvs.com/work/dune/misc/chakobsa_pronunciation.pdf") }) { Text("Pronunciation guide ↗") }
                            }
                            Panel {
                                Label("Desert vocabulary")
                                Text("lekis   ·   dune\nnoqij   ·   sandworm\nmahdi   ·   messiah", lineHeight = 30.sp)
                                Text("Reading only · outside the scored lessons", color = Mist)
                                TextButton({ link("https://dedalvs.com/work/dune-part-two/misc/some_vocab.pdf") }) { Text("Vocabulary sheet ↗") }
                            }
                            Panel {
                                Label("Listening library")
                                Text("Follow along with all 20 reference recordings. The numbers on the phrase sheet match the audio filenames.")
                                TextButton({ link(course.source) }) { Text("Phrase sheet ↗") }
                                TextButton({ link("https://dedalvs.com/work/dune-part-two/misc/audio/") }) { Text("All 20 recordings ↗") }
                            }
                            Panel {
                                Label("How do you say your age?")
                                Text("The creators describe age as years walked. In the council passage, wadzih marks elapsed time. Compare vadzih, which means now. Search the Film dictionary for wadzih or twelve to see the written examples.")
                                TextButton({ link("https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf#page=49") }) { Text("Scene 112 · page 49 ↗") }
                                TextButton({ link("https://static1.squarespace.com/static/5f9f06c44dd1ed19b7080797/t/65fdcee38396e65a1e391bf3/1711132387986/When%2BAll%2BIs%2BSaid%2Bin%2BDune%2Btranscript.pdf#page=15") }) { Text("Creator interview · page 15 ↗") }
                            }
                            Label("Field notes   /   02")
                            Heading("What does the chant mean?")
                            Panel {
                                Label("What we can check")
                                Text("A printed transcription tells us what was written. It cannot, on its own, settle what the words mean. Music can stretch a vowel across several beats.")
                                TextButton({ link("https://www.classicfm.com/composers/zimmer/dune-3-chant-lyrics-explained-lsd/") }) { Text("Read the reporting ↗") }
                            }
                            Panel {
                                Label("Community interpretation")
                                Text("Some listeners hear an invocation of a holy figure. Others divide the sounds into different words. This reading is uncertain and never affects your score.")
                                TextButton({ link("https://www.reddit.com/r/Chakobsa/comments/1yl2jti/official_chant_promotional_material/") }) { Text("Compare interpretations ↗") }
                            }
                            Text("Independent fan project · Film Chakobsa · 0.9.0",color = Mist)
                        }
                        tutor.isNotEmpty() -> TutorView(course,study,today,tutor,{ tutor = it },
                            { update(study.copy(coach = it)) },::link) { kind,rating ->
                            update(study.copy(cueVotes = study.cueVotes.vote(kind,rating)))
                        }
                        talk -> Conversations(course,study,today,update,showStats,{ showStats = it },
                            { id,asWord ->
                                talk = false
                                speak(id)
                                if (asWord) word = id
                            }) { talk = false }
                        page == 1 -> {
                            Dunes()
                            DisplayTitle("Your path")
                            Choice("Conversation tutor") { tutor = "topics" }
                            Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Box(Modifier.weight(1f)) { Choice("Expeditions") { tutor = "trips" } }
                                Box(Modifier.weight(1f)) { Choice("Conversations") { showStats = false; talk = true } }
                            }
                            TrackPicker(track) { track = it }
                            if (track == "Foundations") PreviousPreview(course,study,today,update)
                            if (track == "Grammar") Text("Compare the forms, then practise from memory. These lessons use written examples.",color = Mist)
                            if (track == "Dialogue") Text("Practise production dialogue and rebuild sentences one word at a time.",color = Mist)
                            if (track == "Build") {
                                TrackPicker(branch,listOf("Sentences","Forms")) { branch = it }
                                Text(if (branch == "Sentences") "Fill the gap, build with one spare word, then translate from memory."
                                    else "Change the form to fit the new role. Then recall the spelling without choices.",color = Mist)
                            }
                            course.lessons.forEachIndexed { i,l ->
                                if ((l.track ?: "Foundations") != track) return@forEachIndexed
                                if (track == "Build" && (branch == "Forms") != (l.steps.first().kind == "transform")) return@forEachIndexed
                                Panel {
                                    Label("${(i+1).toString().padStart(2,'0')}   /   " + if (i in study.completed) "Complete" else "Encounter")
                                    Heading(l.title)
                                    Text(l.goal)
                                    l.table?.let { forms ->
                                        var show by rememberSaveable(i) { mutableStateOf(false) }
                                        TextButton({ show = !show }) { Text(if (show) "Hide examples" else if (track == "Build") "Preview examples" else "Compare forms") }
                                        if (show) forms.forEach { Text(it,color = Sand) }
                                    }
                                    Action(if (r?.lesson == i && r.step != null) "Continue" else if (i in study.completed) "Practise again" else "Begin") { open(i) }
                                }
                            }
                        }
                        page == 2 -> {
                            DisplayTitle("Review")
                            Panel {
                                Label("${due.size} skills due")
                                Text(study.nextDate()?.let { "Earliest review · $it" } ?: "Your first review appears after a question.")
                                if (r?.lesson == -1 && r.step != null) Action("Resume review") { page = 0 }
                                else if (due.isNotEmpty()) Action("Start review") { open(-1) }
                            }
                            Choice("Vocabulary mastery") { showStats = true; talk = true }
                            Flashcards(course,study)
                        }
                        page == 4 -> Speaking(course,phrase,word,study,update) { phrase = it }
                        page == 3 -> Dictionary(course,study,update,::speak,::link,scroll)
                        r != null && r.step != null -> Encounter(course,study,update,::speak) { source = it }
                        else -> {
                            Dunes()
                            if (r != null && due.isEmpty()) {
                                Label("Session complete")
                                Heading(r.title(course))
                                val recall = r.first.filterKeys { it.substringAfterLast('/') in typedKinds }
                                if (recall.isNotEmpty()) Text("${recall.values.count { it }} of ${recall.size} typed from memory on the first try.")
                                else Text("${r.first.values.count { it }} of ${r.first.size} correct on the first try.")
                                r.steps.map { it.id }.distinct().forEach { id ->
                                    val e = course.entry(id)
                                    Text("${e.text}   ·   ${e.meaning}")
                                }
                            } else DisplayTitle("Welcome back")
                            Text(study.nextDate()?.let { "Next review · $it" } ?: "Begin a lesson.",color = Mist)
                            if (due.isNotEmpty()) Action("Review ${due.size} due skills") { open(-1) }
                            val next = course.lessons.indices.firstOrNull { it !in study.completed }
                            if (next != null) Action(course.lessons[next].title) { open(next) }
                            if (r != null && due.isEmpty() && r.lesson >= 0) Choice("Practise again") { open(r.lesson) }
                            Choice("Explore film dialogue") { article = true }
                        }
                    }
                }
            }
        }
    }
    source?.let { id ->
        AlertDialog(onDismissRequest = { source = null }, title = { Text(course.entry(id).text) },
            text = { Text("${course.category}\n\n${course.entry(id).credits(course)}\n\n$id · revision ${course.entry(id).revision}\n\n" +
                if (course.entry(id).isGrammar) "Written form from the grammar tables."
                else "Capital letters mark stress. Creator recordings play offline once saved. A production reading may differ from the final cut.") },
            confirmButton = { TextButton({ link(course.entry(id).source(course)) }) { Text("Open PDF ↗") } },
            dismissButton = { TextButton({ source = null }) { Text("Close") } })
    }
    pending?.let { n ->
        AlertDialog(onDismissRequest = { pending = null },title = { Text("Switch sessions?") },
            text = { Text("Your recorded answers will stay saved. This replaces the unfinished question queue.") },
            confirmButton = { TextButton({ begin(n) }) { Text("Switch") } },
            dismissButton = { TextButton({ pending = null }) { Text("Cancel") } })
    }
}

@Composable
fun Encounter(course: Course, study: Study, update: (Study) -> Unit, speak: (String) -> Unit, source: (String) -> Unit) {
    val r = study.run!!
    val s = r.step!!
    val e = course.entry(s.id)
    fun answer(v: String) = update(study.answer(course,v,LocalDate.now().toEpochDay()))
    if (r.index == 0 && s.kind == "show") Dunes()
    Label("${r.title(course)}   ·   ${r.index+1} / ${r.steps.size}")
    LinearProgressIndicator(progress = { (r.index + 1f)/r.steps.size },modifier = Modifier.fillMaxWidth())
    if (s.kind == "show") {
        Text(e.usage,fontSize = 18.sp)
        Panel {
            Heading(e.text)
            Text(e.meaning,color = Sand,fontSize = 21.sp)
            if (e.isGrammar) Label("Grammar · written practice") else {
                Text(e.stress,fontSize = 18.sp)
                Text("Capitals mark stress. Listen, then repeat aloud.",color = Mist)
                Listen(e.id)
                Text(if (e.id in LocalVoice.current.saved) "Saved for offline listening" else "Online · Save all audio in Speak", color = Mist, fontSize = 13.sp)
                TextButton({ speak(e.id) }) { Text("Practise speaking") }
            }
        }
    } else {
        if (s.kind == "read" || s.kind == "stress") Heading(e.text)
        when (s.kind) {
            "gap" -> Label("Complete the line")
            "build" -> Label("Use ${s.words(e).size} words · one spare")
            "translate" -> Label("Translate into Chakobsa")
            "transform" -> Label("Change the form")
            "inflect" -> Label("Write the form")
        }
        Text(s.question(e),fontSize = 22.sp,lineHeight = 28.sp)
        if (s.kind == "gap" && r.correct == null) Panel { Heading(s.gap(e)) }
        if (r.correct != null) {
            Panel {
                Text(when {
                    !r.correct -> "Try this one again later"
                    r.hinted -> "Correct with a hint"
                    else -> "Correct"
                },color = if (r.correct) Mint else Sand,fontSize = 20.sp)
                if (!r.correct) Text("Your answer · ${r.draft.ifBlank { "Skipped" }}",color = Mist)
                if (s.kind == "gap") Text("Missing word · ${s.solution(e)}",color = Sand)
                Heading(e.text)
                Text(if (e.isGrammar) e.meaning else "${e.meaning}   ·   ${e.stress}")
                Text(e.usage)
                if (!e.isGrammar) Listen(e.id)
            }
        } else if (s.isBank) {
            val needed = s.words(e).size
            val words = s.options.orEmpty()
            val chosen = r.draft.split(' ').filter { it.isNotEmpty() }
            fun compose(wordsInOrder: List<String>) = update(study.copy(run = r.copy(draft = wordsInOrder.joinToString(" "))))
            if (s.kind == "order") Label("Build the sentence")
            Panel {
                Text(r.draft.ifEmpty { "Tap the words in order" },color = Sand,fontSize = 21.sp)
                Row(verticalAlignment = Alignment.CenterVertically) {
                    TextButton({ compose(chosen.dropLast(1)) },enabled = chosen.isNotEmpty()) { Text("Undo") }
                    TextButton({ compose(emptyList()) },enabled = chosen.isNotEmpty()) { Text("Clear words") }
                    Spacer(Modifier.weight(1f))
                    Text("${chosen.size} / $needed",color = Mist)
                }
            }
            if (chosen.size < needed) {
                words.filterNot { it in chosen }.chunked(2).forEach { pair ->
                    Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        pair.forEach { word ->
                            OutlinedButton({ compose(chosen + word) },modifier = Modifier.weight(1f).heightIn(min = 50.dp)) {
                                Text(word,color = Sand,fontSize = 17.sp)
                            }
                        }
                    }
                }
            }
            Action("Check order",chosen.size == needed) { answer(r.draft) }
        } else if (s.isTyped) {
            OutlinedTextField(r.draft,{ update(study.copy(run = r.copy(draft = it.take(80)))) },
                modifier = Modifier.fillMaxWidth(),singleLine = true,label = { Text("Type in Chakobsa") },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Ascii,autoCorrectEnabled = false))
            Action("Check",r.draft.isNotBlank()) { answer(r.draft) }
            Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween) {
                if (!r.hinted) TextButton({ update(study.copy(run = r.copy(hinted = true))) }) { Text("Hint") }
                else Text("Starts with ${e.text.first()}…",Modifier.padding(top = 12.dp))
                TextButton({ answer("") }) { Text("Show me") }
            }
        } else {
            s.options.orEmpty().forEach { option -> Choice(option) { answer(option) } }
        }
    }
    if (r.correct != null || s.kind == "show") {
        Action(if (r.index == r.steps.lastIndex) "Finish" else "Continue") { update(study.advance()) }
        TextButton({ source(e.id) }) { Text("Source  ·  ${e.id}") }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun TrackPicker(selected: String, names: List<String> = tracks, select: (String) -> Unit) {
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        names.forEach { name ->
            FilterChip(selected == name,{ select(name) },{ Text(name) })
        }
    }
}

@Composable
private fun Filters(names: List<String>, selected: String, select: (String) -> Unit) {
    Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        names.forEach { name ->
            FilterChip(selected == name,{ select(name) },{ Text(name) })
        }
    }
}

@Composable
private fun BookPicker(books: List<Book>, book: Book?, select: (Int) -> Unit) {
    var open by remember { mutableStateOf(false) }
    Box {
        OutlinedButton({ open = true },modifier = Modifier.fillMaxWidth()) {
            Text((book?.let { "${it.number} · ${it.title}" } ?: "All six novels") + "    ▾")
        }
        DropdownMenu(expanded = open, onDismissRequest = { open = false }) {
            DropdownMenuItem(text = { Text("All six novels") }, onClick = { select(0); open = false })
            books.forEach { b ->
                DropdownMenuItem(text = { Text("${b.number} · ${b.title}") }, onClick = { select(b.number); open = false })
            }
        }
    }
}

@Composable
private fun FamilyPicker(terms: List<Term>, family: String?, select: (String?) -> Unit) {
    var open by remember { mutableStateOf(false) }
    val families = remember(terms) { terms.families() }
    Box {
        OutlinedButton({ open = true },modifier = Modifier.fillMaxWidth()) {
            Text((family ?: "All word families") + "    ▾")
        }
        DropdownMenu(expanded = open,onDismissRequest = { open = false }) {
            DropdownMenuItem(text = { Text("All word families") },onClick = { select(null); open = false })
            families.forEach { name ->
                val gloss = terms.first { it.family == name }.meaning.substringBefore(" · ")
                val title = if (name == "Pronouns") name else "$name · $gloss"
                DropdownMenuItem(text = { Text(title) },onClick = { select(name); open = false })
            }
        }
    }
}

@Composable
fun Flashcards(course: Course, study: Study) {
    var onlySaved by rememberSaveable { mutableStateOf(false) }
    var collection by rememberSaveable { mutableStateOf("All") }
    var volume by rememberSaveable { mutableIntStateOf(0) }
    val book = course.books.getOrNull(volume - 1).takeIf { collection == "Books" }
    var family by rememberSaveable { mutableStateOf<String?>(null) }
    val terms = remember(course) { course.dictionary() }
    var index by rememberSaveable(onlySaved,collection,volume,family) { mutableIntStateOf(0) }
    var flip by rememberSaveable(onlySaved,collection,volume,family) { mutableStateOf(false) }
    val deck = remember(terms,study.saved,collection,onlySaved,book,family) {
        terms.lookup("",collection,if (onlySaved) study.saved else null,book,family)
    }
    Label("Flashcards   /   free practice")
    Filters(collections,collection) { collection = it }
    if (collection == "Books") BookPicker(course.books,book) { volume = it }
    if (collection == "Grammar") FamilyPicker(terms,family) { family = it }
    TextButton({ onlySaved = !onlySaved }) {
        Text(if (onlySaved) "Show all words" else "Use bookmarks")
    }
    if (deck.isEmpty()) Text("Save a word from this collection in the dictionary first.")
    else {
        val e = deck[index % deck.size]
        Panel {
            Label("${e.label} · ${index % deck.size + 1} / ${deck.size}")
            Heading(if (flip) e.text else e.meaning)
            if (flip) {
                e.stress?.let { Text(it,color = Sand) }
                if (!e.isLesson) Text(e.note)
                if (e.isBook) Text(book?.scenes?.get(e.id) ?: e.location,color = Mist)
                e.clip?.let { Listen(it) }
            }
            Choice(if (flip) "Hide" else "Flip") { flip = !flip }
            Action("Next card") { index++; flip = false }
        }
    }
}

@Composable
fun Dictionary(
    course: Course, study: Study, update: (Study) -> Unit,
    speak: (String) -> Unit, link: (String) -> Unit, scroll: ScrollState
) {
    var search by rememberSaveable { mutableStateOf("") }
    var collection by rememberSaveable { mutableStateOf("All") }
    var onlySaved by rememberSaveable { mutableStateOf(false) }
    var volume by rememberSaveable { mutableIntStateOf(0) }
    val book = course.books.getOrNull(volume - 1).takeIf { collection == "Books" }
    var family by rememberSaveable { mutableStateOf<String?>(null) }
    var expanded by rememberSaveable(search,collection,onlySaved,volume,family) { mutableStateOf<String?>(null) }
    var limit by rememberSaveable(search,collection,onlySaved,volume,family) { mutableIntStateOf(15) }
    val focus = LocalFocusManager.current
    var library by rememberSaveable { mutableStateOf(false) }
    // A previous result can be far below the collection controls after a new search.
    LaunchedEffect(search, collection, onlySaved, volume, family, library) { scroll.scrollTo(0) }
    val terms = remember(course) { course.dictionary() }
    val results = remember(terms,search,collection,onlySaved,study.saved,book,family) {
        terms.lookup(search,collection,if (onlySaved) study.saved else null,book,family)
    }
    if (library) {
        BackHandler { library = false }
        TextButton({ library = false }) { Text("Back to dictionary") }
        ExpandedLibrary(course,link) { word ->
            collection = "Books"
            volume = 0
            onlySaved = false
            search = word
            library = false
        }
        return
    }
    Row(Modifier.fillMaxWidth(),verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) { DisplayTitle("Dictionary") }
        TextButton({ focus.clearFocus(); library = true },Modifier.widthIn(max = 124.dp)) { Text("Expanded universe") }
    }
    OutlinedTextField(search,{ search = it },Modifier.fillMaxWidth(),singleLine = true,
        keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search,autoCorrectEnabled = false),
        keyboardActions = KeyboardActions(onSearch = { focus.clearFocus() }),
        label = { Text("English or Chakobsa") },
        trailingIcon = { if (search.isNotEmpty()) IconButton({ search = "" }) { Icon(Icons.Default.Close,"Clear") } })
    Filters(collections,collection) { collection = it }
    if (collection == "Grammar") FamilyPicker(terms,family) { family = it; search = "" }
    if (collection == "Books") {
        BookPicker(course.books,book) { volume = it }
        if (book == null) {
            Label("Six novels · ${course.books.sumOf { it.mentions }} mentions of Chakobsa")
            Text("Pick a novel for page notes. Literary cards cover Chakobsa in context. Fremen terms and other vocabulary have separate labels.", color = Mist)
        } else {
            var showNotes by rememberSaveable(volume) { mutableStateOf(false) }
            Label("${book.mentions} mentions of Chakobsa · ${book.scenes.size} cards")
            Text(book.focus,color = Mist)
            TextButton({ showNotes = !showNotes }) {
                Text(if (showNotes) "Hide source notes" else "Show source notes")
            }
            if (showNotes) {
                Text("EPUB · ISBN ${book.isbn}",color = Sand)
                Text("Pages refer to this edition. A text match locates a spelling. The publisher preview may omit the page.",color = Mist)
                if (book.passages.isEmpty()) Text("No explicit mention of the language by name. Unlabelled speech is still possible.")
                book.passages.forEach { passage ->
                    Text("p. ${passage.page} · ${passage.note}")
                }
            }
        }
    }
    Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween,verticalAlignment = Alignment.CenterVertically) {
        Text("${results.size} of ${terms.size} entries",color = Mist)
        FilterChip(onlySaved,{ onlySaved = !onlySaved },{ Text("Bookmarks") })
    }
    if (results.isEmpty()) Text("No matches. Try a different collection or search.")
    results.take(limit).forEach { e ->
        key(e.id) {
            val marked = e.id in study.saved
            val open = expanded == e.id
            Column(Modifier.fillMaxWidth().background(SurfaceInk,Round)) {
                Row(Modifier.fillMaxWidth().clickable {
                    focus.clearFocus()
                    expanded = if (open) null else e.id
                }.padding(16.dp),
                    verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f),verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Label(e.label)
                        Text(e.text,fontSize = 21.sp)
                        Text(e.meaning,color = Mist)
                    }
                    if (marked) Text("★",color = Sand)
                    Icon(if (open) Icons.Default.KeyboardArrowUp else Icons.Default.KeyboardArrowDown,
                        if (open) "Collapse" else "Details",tint = Sand)
                }
                if (open) {
                    Column(Modifier.padding(horizontal = 16.dp).padding(bottom = 12.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        e.stress?.let { Text(it,color = Sand) }
                        e.evidence?.let { Text(it,color = Sand,fontSize = 14.sp) }
                        e.aliases?.let { Text("Related spellings · ${it.joinToString(" · ")}",color = Mist) }
                        e.family?.let { name ->
                            if (name != family || collection != "Grammar") TextButton({
                                family = name; collection = "Grammar"; search = ""; onlySaved = false
                            }) { Text("Compare forms · $name") }
                        }
                        Text(e.note)
                        e.clip?.let { Listen(it) }
                        if (!e.isBook) {
                            Text(e.location,color = Mist,fontSize = 13.sp)
                            TextButton({ link(e.url) }) { Text("Open source PDF ↗") }
                        } else if (book != null && book.url != e.url) {
                            Text("Source · ${e.location}",color = Mist,fontSize = 13.sp)
                        }
                        if (e.isBook) (book?.let { listOf(it) } ?: course.books).forEach { source ->
                            source.scenes[e.id]?.let { scene ->
                                Text("${source.title} · $scene",color = Mist,fontSize = 14.sp)
                                TextButton({ link(source.url) }) { Text("Publisher sample · ${source.number} ↗") }
                            }
                        }
                        Row {
                            if (e.id in course.practice) TextButton({ speak(e.id) }) {
                                Text(if (e.isLesson) "Speak" else "Practise word")
                            }
                            TextButton({ update(study.copy(saved = if (marked) study.saved - e.id else study.saved + e.id)) }) {
                                Text(if (marked) "Remove bookmark" else "Bookmark")
                            }
                        }
                    }
                }
            }
        }
    }
    if (limit < results.size) Choice("Show more · ${results.size-limit} remaining") { limit += 15 }
}
