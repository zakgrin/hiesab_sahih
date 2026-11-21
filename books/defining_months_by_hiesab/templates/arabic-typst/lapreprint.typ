#import "frontmatter.typ": orcidLogo, loadFrontmatter

// ---------------------------------------------------------------
// Arabic settings
// ---------------------------------------------------------------
// true  -> Arabic-Indic digits (١٢٣) for pages, dates, footnotes, headings
// false -> Western digits (123). Use this if your Typst version
//          complains about the "١" numbering pattern.
#let use-arabic-digits = false

#let num-pattern = if use-arabic-digits { "١" } else { "1" }
#let default-heading-numbering = if use-arabic-digits { "١.١.١" } else { "1.1.1" }
#let equation-numbering = if use-arabic-digits { "(١)" } else { "(1)" }

#let num(n) = numbering(num-pattern, n)

#let ar-months = (
  "يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو",
  "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر",
)

// e.g. ١ نوفمبر ٢٠٢٦
#let fmt-date(d) = [#num(d.day()) #ar-months.at(d.month() - 1) #num(d.year())]

// عدد العناوين الرئيسية قبل الفصل الأول (الشكر، المقدمة...):
// تكون في الوسط وبلا ترقيم للعناوين ولا للصفحات؛ والترقيم يبدأ بعدها.
#let centered-heading-count = 3
#let first-numbered-chapter = centered-heading-count + 1

// حجم الخط الواحد للمتن والملخص
#let body-size = 15pt

// Latest chapter (level 1) and section (level 2) up to the given page,
// shown as "chapter: section". Call it inside `context`.
#let chapter-section(current) = {
  let chap = none
  let sec = none
  for h in query(heading).filter(h => h.level <= 2 and h.location().page() <= current) {
    if h.level == 1 {
      chap = h.body
      sec = none
    } else {
      sec = h.body
    }
  }
  if chap == none { return none }
  if sec == none { chap } else { [#chap: #sec] }
}

// Headings up to this level start on a new page (1 = chapters only,
// 2 = chapters and sections).
#let pagebreak-heading-levels = 1

// Eight-pointed Islamic star (two overlapping squares) with the page number inside
#let star8(d, fill-color, stroke-color) = {
  let r = d / 2
  let pts = range(16).map(i => {
    let ang = i * 22.5deg
    let rr = if calc.even(i) { r } else { r * 0.76 }
    (r + rr * calc.sin(ang), r - rr * calc.cos(ang))
  })
  polygon(fill: fill-color, stroke: 0.8pt + stroke-color, ..pts)
}

// true  -> simple: two overlapping squares (8-pointed star outline)
// false -> filled star with a circle around the number
#let simple-ornament = false

#let page-ornament(n, color) = {
  if simple-ornament {
    let side = 0.95cm
    let d = 1.4 * side
    box(width: d, height: d, {
      place(center + horizon, square(size: side, stroke: 0.8pt + color))
      place(center + horizon, rotate(45deg, square(size: side, stroke: 0.8pt + color)))
      place(center + horizon, text(size: 9pt, weight: "bold", fill: color, num(n)))
    })
  } else {
    let d = 0.9cm
    box(width: d, height: d, {
      place(center + horizon, star8(d, color.lighten(85%), color))
      place(center + horizon, circle(radius: d * 0.28, fill: white, stroke: 0.5pt + color))
      place(center + horizon, text(size: 8pt, weight: "bold", fill: color, num(n)))
    })
  }
}

// نص عادي من محتوى (لاكتشاف البسملة)
#let plain(c) = {
  if type(c) == str { c }
  else if c.has("text") { c.text }
  else if c.func() == box { "" }
  else if c.has("children") { (c.children.map(plain) + ("",)).join("") }
  else if c.has("body") { plain(c.body) }
  else if c.has("child") { plain(c.child) }
  else if c == [ ] { " " }
  else { "" }
}

#let is-basmala(body) = {
  let t = plain(body)
  t = t.replace(regex("[\u{064B}-\u{065F}\u{0670}\u{0640}]"), "")
  t = t.replace("\u{0671}", "ا")
  t = t.replace(regex("\\s+"), " ")
  t.contains("بسم الله الرحمن الرحيم") and t.clusters().len() < 40
}

// البسملة في الوسط بين نجمتين إسلاميتين وخطين
#let basmala-band(body) = block(width: 100%, above: 24pt, below: 24pt,
  align(center, body))

#let default-fonts = ("Amiri", "Noto Naskh Arabic", "Traditional Arabic")

#let template(
  // The paper's title.
  title: "Paper Title",
  subtitle: none,

  // An array of authors. For each author you can specify a name, orcid, and affiliations.
  authors: (),
  // The affiliations list. Include an id and `name` in each affiliation.
  affiliations: (),
  // The paper's abstract. Can be omitted if you don't have one.
  abstract: none,
  // The short-title is shown in the running header
  short-title: none,
  // The short-citation is shown in the running header
  short-citation: auto,
  // The venue is shown in the footer
  venue: none,
  // An image path that is shown in the top of the page margin. Can also be content.
  logo: none,
  // A DOI, e.g. `10.10123/123456`, not a URL
  doi: none,
  heading-numbering: default-heading-numbering,
  // Show an Open Access badge on the first page
  open-access: true,
  // A list of keywords to display after the abstract
  keywords: (),
  // The "kind" of the content, shown as the title of the margin content on the first page.
  kind: none,
  // Content to put on the margin of the first page
  margin: (),
  paper-size: "a4",
  // A color for the theme of the document
  theme: blue.darken(30%),
  // Date published. Set to `none` to hide the date everywhere.
  date: none,
  // Font for the whole document
  font-face: none,
  // The path to a bibliography file
  bibliography-file: none,
  bibliography-style: "apa",
  // The paper's content.
  body
) = {
  let spacer = text(fill: gray)[#h(8pt) | #h(8pt)]

  // Fonts and language. This must come BEFORE `set page` so that the
  // header and footer are also right-to-left.
  let fonts = if font-face == none { default-fonts } else { font-face }
  set text(lang: "ar", dir: rtl, font: fonts, size: body-size)
  set par(spacing: 2em, justify: true, linebreaks: "optimized", leading: 1.2em)
  set footnote(numbering: num-pattern)
  // Code/raw blocks (e.g. text indented by 4 spaces in Markdown) use the same Arabic font
  show raw: set text(font: fonts, size: body-size)

  // Dates
  let dates = if date == none {
    none
  } else if type(date) == datetime {
    ((title: "تاريخ النشر", date: date),)
  } else if type(date) == dictionary {
    (date,)
  } else {
    date
  }
  date = if dates != none { dates.at(0).date } else { none }

  // Short citation, e.g. الطرابلسي، ٢٠٢٦
  let year = if date != none { [، #num(date.year())] }
  let last-name(a) = a.name.split(" ").last()
  if (short-citation == auto and authors.len() == 1) {
    short-citation = [#last-name(authors.at(0))#year]
  } else if (short-citation == auto and authors.len() == 2) {
    short-citation = [#last-name(authors.at(0)) و#last-name(authors.at(1))#year]
  } else if (short-citation == auto and authors.len() > 2) {
    short-citation = [#last-name(authors.at(0)) وآخرون#year]
  } else if (short-citation == auto) {
    short-citation = none
  }

  // Set document metadata.
  set document(title: title, author: authors.map(author => author.name))

  show link: it => [#text(fill: theme)[#it]]
  show ref: it => [#text(fill: theme)[#it]]

  // عبارات التعظيم والصلاة بنقش إسلامي (تعمل على العبارة المكتوبة كاملة بلا تشكيل)
  show "صلى الله عليه وسلم": text(fill: theme, "ﷺ")
  show "جل جلاله": text(fill: theme, "ﷻ")
  // الرموز إذا كتبتها مباشرة في الماركداون: ﷺ ﷻ ﷲ بلون القالب
  show regex("[\u{FDFA}\u{FDFB}\u{FDF2}]"): it => text(fill: theme, it)
  // لإضافة عبارة أخرى أضفها بعد | داخل القوسين
  show regex("عز وجل|تبارك وتعالى"): it => text(fill: theme, it)

  // Normal page margins (no side notes).
  set page(
    paper-size,
    margin: (x: 2.5cm, y: 2.5cm),
    header: context {
      let current = here().page()
      let heads = query(heading.where(level: 1))
      let first-page = if heads.len() >= first-numbered-chapter {
        heads.at(first-numbered-chapter - 1).location().page()
      } else { none }

      // Before the first chapter (cover, abstract): no header
      if first-page == none or current < first-page { return none }
      // Pages that carry a chapter title: no header
      if heads.any(h => h.location().page() == current) { return none }

      // Chapters: odd pages show "chapter: section", even pages show the book title
      let page-no = current - first-page + 1
      let label = if calc.odd(page-no) {
        chapter-section(current)
      } else {
        if short-title != none { short-title } else { title }
      }
      block(width: 100%, stroke: (bottom: 0.5pt + gray), inset: (bottom: 6pt),
        align(if calc.odd(page-no) { right } else { left }, text(size: 9pt, fill: gray.darken(50%), label)))
    },
    footer: context {
      let heads = query(heading.where(level: 1))
      if heads.len() < first-numbered-chapter { return none }
      let start = heads.at(first-numbered-chapter - 1).location().page()
      let current = here().page()
      if current < start { return none }
      // Pages that carry a chapter title: no footer, no page number
      if heads.any(h => h.location().page() == current) { return none }
      grid(columns: (1fr, auto, 1fr), column-gutter: 8pt, align: horizon,
        line(length: 100%, stroke: 0.6pt + theme),
        page-ornament(current - start + 1, theme),
        line(length: 100%, stroke: 0.6pt + theme),
      )
    }
  )

  // Equations
  set math.equation(numbering: equation-numbering)
  show math.equation: set block(spacing: 1em)

  // Lists
  set enum(indent: 10pt, body-indent: 9pt)
  set list(indent: 10pt, body-indent: 9pt)

  // Headings
  let skipped = first-numbered-chapter - 1
  let heading-format = (..nums) => {
    let n = nums.pos()
    if n.first() <= skipped { return none }
    n.at(0) = n.first() - skipped
    numbering(heading-numbering, ..n)
  }
  set heading(numbering: if heading-numbering == none { none } else { heading-format })
  show heading: it => context {
    let levels = counter(heading).at(here())
    let number = if it.numbering != none { numbering(it.numbering, ..levels) } else { none }
    if it.level == 1 {
      let heads = query(heading.where(level: 1))
      let idx = heads.position(h => h.location() == it.location())
      let centered = idx != none and idx < centered-heading-count
      v(30pt, weak: true)
      block(width: 100%, align(if centered { center } else { start },
        text(30pt, weight: "bold", fill: theme)[#if number != none [#number. ]#it.body]))
      v(48pt, weak: true)
    } else if it.level == 2 {
      set par(first-line-indent: 0pt)
      v(18pt, weak: true)
      block(width: 100%, text(19pt, weight: "bold")[#if number != none [#number. ]#it.body])
      v(12pt, weak: true)
    } else {
      v(12pt, weak: true)
      block(width: 100%, text(16pt, weight: "bold")[#if number != none [#number. ]#it.body])
      v(8pt, weak: true)
    }
  }

  // Start each chapter (and optionally each section) on a new page.
  // Declared after the heading style above, so the break comes first.
  show heading: it => {
    if it.level <= pagebreak-heading-levels { pagebreak(weak: true) }
    it
  }

  // Logo (top of the page, in the normal flow)
  if (logo != none) {
    align(start, box(width: 3cm, {
      if (type(logo) == content) {
        logo
      } else {
        image(logo, width: 100%)
      }
    }))
    v(8pt)
  }

  // Cover page: title, subtitle, author(s) - no header, no page number
  align(center + horizon, block(width: 100%, {
    text(lang: "ar", dir: rtl, 30pt, weight: "bold", fill: theme, title)
    if subtitle != none {
      v(18pt)
      text(lang: "ar", dir: rtl, 17pt, fill: gray.darken(30%), subtitle)
    }
    v(36pt)
    line(length: 30%, stroke: 1pt + gray)
    v(36pt)
    if authors.len() > 0 {
      text(lang: "ar", dir: rtl, 18pt, weight: "semibold", {
        authors.map(author => {
          author.name
          if "affiliations" in author {
            super(author.affiliations)
          }
          if "orcid" in author {
            orcidLogo(orcid: author.orcid)
          }
        }).join("، ", last: " و")
      })
    }
    if affiliations.len() > 0 {
      v(10pt)
      text(lang: "ar", dir: rtl, 12pt, fill: gray.darken(30%), {
        affiliations.map(affiliation => {
          super(affiliation.id)
          h(1pt)
          affiliation.name
        }).join("، ")
      })
    }
  }))
  pagebreak()

  // Abstract
  let abstracts
  if (type(abstract) == content or type(abstract) == str) {
    abstracts = ((title: "الملخص", content: abstract),)
  } else {
    abstracts = abstract
  }

  if (abstracts != none and abstracts.len() > 0) {
    block(inset: (top: 16pt, bottom: 16pt), width: 100%,
      stroke: (top: 1pt + gray, bottom: 1pt + gray),
      text(lang: "ar", dir: rtl, font: fonts, size: body-size, {
        abstracts.map(abs => {
          set par(justify: true)
          text(fill: theme, weight: "bold", size: 16pt, abs.title)
          parbreak()
          abs.content
        }).join(parbreak())
      }))
  }
  if (keywords.len() > 0) {
    block(width: 100%, align(right, text(lang: "ar", dir: rtl, size: 13pt, {
      text(fill: theme, weight: "semibold", "الكلمات المفتاحية")
      h(8pt)
      keywords.join("، ")
    })))
  }
  v(10pt)

  // Center the basmalah; justify all other body paragraphs.
  show par: it => {
    if is-basmala(it) {
      basmala-band(it)
    } else {
      it
    }
  }

  // The paper's contents.
  {
    set par(justify: true, linebreaks: "optimized")
    body
  }

  // Former side-note items (acknowledgements, data availability) go at the end
  for side in margin {
    block(width: 100%, {
      if ("title" in side) {
        text(fill: theme, weight: "bold", side.title)
        parbreak()
      }
      side.content
    })
  }

  if (bibliography-file != none) {
    show bibliography: set text(10pt)
    bibliography(bibliography-file, title: text(14pt, "المراجع"), style: bibliography-style)
  }
}
