# Dashboard interactif : Émissions de CO2 par pays
# Données : Our World in Data (chargées directement depuis GitHub)
#   - https://github.com/owid/co2-data
# Exercice : Une même donnée, plusieurs interprétations (règles GoldenViz)

library(shiny)
library(bslib)
library(dplyr)
library(tidyr)
library(ggplot2)
library(plotly)
library(DT)

# ---------- Import et nettoyage ----------
url_owid <- "https://raw.githubusercontent.com/owid/co2-data/master/owid-co2-data.csv"
raw <- read.csv(url_owid, stringsAsFactors = FALSE)

# On retire les agrégats (World, Asia, OECD, etc.) pour ne garder que les pays
co2_data <- raw %>%
  filter(!is.na(iso_code), nchar(iso_code) == 3, !grepl("^OWID_", iso_code)) %>%
  mutate(
    annee = as.integer(year),
    pop_m = population / 1e6
  )

annee_max <- max(co2_data$annee[!is.na(co2_data$co2) & !is.na(co2_data$co2_per_capita)], na.rm = TRUE)
pays_focus_defaut <- c("China", "United States", "India", "Germany", "France")
tous_pays <- sort(unique(co2_data$country))

# ---------- Style des graphiques ----------
bleu  <- "#1F3A5F"
rouge <- "#C0392B"
gris  <- "#B8C0CA"

palette_focus <- c(
  "China"         = "#D55E00",
  "United States" = "#0072B2",
  "India"         = "#009E73",
  "Germany"       = "#E69F00",
  "France"        = "#CC79A7",
  "Autres pays"   = "#B8C0CA"
)

theme_co2 <- theme_minimal(base_size = 12) +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    panel.grid.major.y = element_line(color = "#E3E5E8"),
    legend.title = element_blank()
  )

# Graphique interactif sans barre d'outils
rendre <- function(p) {
  ggplotly(p, tooltip = "text") %>% config(displayModeBar = FALSE)
}

# Barres horizontales triées : top n d'une variable
barres_pays <- function(d, variable, etiquette_unite, couleur = bleu, n = 10) {
  d <- d %>%
    filter(!is.na(.data[[variable]])) %>%
    arrange(desc(.data[[variable]])) %>%
    head(n)
  d$country <- factor(d$country, levels = rev(d$country))
  d$Info <- paste0(d$country, " : ", round(d[[variable]], 1), " ", etiquette_unite)

  p <- ggplot(d, aes(x = country, y = .data[[variable]], text = Info)) +
    geom_col(fill = couleur) +
    coord_flip() +
    labs(x = "", y = etiquette_unite) +
    theme_co2 +
    theme(
      panel.grid.major.x = element_line(color = "#E3E5E8"),
      panel.grid.major.y = element_blank()
    )
  rendre(p)
}

css <- "
  h2 { font-weight: 600; font-size: 1.6rem; margin-bottom: 0; }
  h5 { font-weight: 600; margin-top: 1.2rem; }
  .source { color: #6c757d; margin-bottom: 1rem; }
  .well { background: #F5F6F8; border: none; border-radius: 0; }
  .kpi { border-left: 3px solid #1F3A5F; padding-left: 12px; margin-bottom: 1rem; }
  .kpi .label { color: #6c757d; font-size: 0.85rem; }
  .kpi .valeur { font-size: 1.7rem; font-weight: 600; line-height: 1.2; }
  .note-biais { background: #F5F6F8; border-left: 3px solid #C0392B; padding: 10px 14px; margin-top: 10px; font-size: 0.92rem; }
  .note-gv { background: #F5F6F8; border-left: 3px solid #1F3A5F; padding: 10px 14px; margin-top: 10px; font-size: 0.92rem; }
"

# ---------- Interface ----------
ui <- fluidPage(
  theme = bs_theme(version = 5, primary = bleu),
  tags$head(tags$style(HTML(css))),

  titlePanel(title = NULL, windowTitle = "Émissions de CO2 — DataViz"),
  h2("Émissions de CO₂ : une même donnée, plusieurs interprétations"),
  div(class = "source", "Source : Our World in Data (owid-co2-data.csv). Émissions territoriales hors agrégats régionaux."),

  sidebarLayout(
    sidebarPanel(
      width = 3,
      sliderInput("annee_ref", "Année de référence (classements)",
                  min = 1950, max = annee_max, value = annee_max, sep = ""),
      numericInput("pop_min", "Population minimale (millions, ratio/hab)",
                   value = 1, min = 0, max = 100, step = 1),
      selectizeInput("pays", "Pays mis en avant",
                     choices = tous_pays, selected = pays_focus_defaut,
                     multiple = TRUE, options = list(plugins = list("remove_button"))),
      helpText("Seuls les pays dotés d'un code ISO à 3 lettres sont conservés afin d'éviter les doubles comptes (ex : World, Asia, OECD).")
    ),

    mainPanel(
      width = 9,
      # Indicateurs clés
      fluidRow(
        column(4, div(class = "kpi", div(class = "label", "Émissions mondiales (pays filtrés)"),
                      div(class = "valeur", textOutput("kpi_total")))),
        column(4, div(class = "kpi", div(class = "label", "1er émetteur total"),
                      div(class = "valeur", textOutput("kpi_top_abs")))),
        column(4, div(class = "kpi", div(class = "label", "1er émetteur par habitant"),
                      div(class = "valeur", textOutput("kpi_top_hab"))))
      ),

      tabsetPanel(
        # Onglet 1 : Deux représentations, deux interprétations opposées
        tabPanel("1. Indicateurs",
                 fluidRow(
                   column(6, h5("Top 10 : émissions totales (Mt CO₂)"),
                          plotlyOutput("top_total", height = "340px")),
                   column(6, h5("Top 10 : émissions par habitant (t CO₂/hab)"),
                          plotlyOutput("top_hab", height = "340px"))
                 ),
                 div(class = "note-biais",
                     HTML("<strong>Interprétation divergente :</strong> En volume absolu, la Chine, les États-Unis et l'Inde dominent largement. Par habitant, l'Inde disparaît du haut du classement et des pays moins peuplés passent en tête. Le premier indicateur reflète un effet de masse démographique ; le second mesure l'empreinte individuelle moyenne.")),
                 h5("Données détaillées des principaux émetteurs"),
                 DTOutput("table_pays")
        ),

        # Onglet 2 : Impact de la période
        tabPanel("2. Période",
                 h5("Cumul historique des émissions (depuis 1850)"),
                 plotlyOutput("cumul_hist", height = "380px"),
                 div(class = "note-biais",
                     HTML("<strong>Impact de la période :</strong> Sur une seule année, la Chine domine en volume. Sur le cumul historique depuis 1850, la responsabilité accumulée des pays industrialisés plus tôt (États-Unis, Europe) ressort nettement."))
        ),

        # Onglet 3 : Version améliorée (GoldenViz)
        tabPanel("3. Version GoldenViz",
                 h5("Les grands émetteurs totaux ne sont pas tous les plus émetteurs par habitant"),
                 plotlyOutput("goldenviz_plot", height = "460px"),
                 div(class = "note-gv",
                     HTML("<strong>Règles GoldenViz appliquées (6 règles) :</strong><br>
                          1. <em>Message explicite</em> : titre analytique résumant le constat.<br>
                          2. <em>Intégrité des échelles</em> : axe Y à 0, échelle logarithmique de la population annoncée.<br>
                          3. <em>Hiérarchie visuelle</em> : pays non sélectionnés en gris neutre pour limiter le bruit.<br>
                          4. <em>Étiquetage direct</em> : valeurs clés affichées au survol et sur les points sélectionnés.<br>
                          5. <em>Accessibilité</em> : palette Okabe-Ito lisible par les personnes daltoniennes.<br>
                          6. <em>Traçabilité</em> : source OWID, année et filtre de population précisés."))
        ),

        # Onglet 4 : Limites & Méthode
        tabPanel("4. Limites",
                 h5("Limites des données et biais potentiels"),
                 tags$ul(
                   tags$li(tags$strong("Émissions territoriales vs consommation :"),
                           " le fichier principal mesure les émissions produites sur le territoire. Les émissions importées via les biens manufacturés (ex : produits fabriqués en Chine et consommés en Europe) ne sont pas réattribuées."),
                   tags$li(tags$strong("Effet des petits États sur les ratios :"),
                           " sans filtre de population minimale, des territoires très peuplés ou micro-États faussent la lecture du classement par habitant."),
                   tags$li(tags$strong("Agrégats mélangés :"),
                           " OWID fournit aussi les continents et groupes de revenus dans le même CSV. Ne pas filtrer sur le code ISO fausse les totaux et classements."),
                   tags$li(tags$strong("Données manquantes :"),
                           " certains pays historiques ou petits territoires ont des séries incomplètes selon l'année sélectionnée.")
                 )
        )
      )
    )
  )
)

# ---------- Serveur ----------
server <- function(input, output) {

  # Données de l'année de référence
  d_ref <- reactive({
    co2_data %>%
      filter(annee == input$annee_ref, !is.na(co2), !is.na(co2_per_capita))
  })

  # Données filtrées avec seuil de population (pour les ratios par habitant)
  d_ref_pop <- reactive({
    d_ref() %>% filter(!is.na(pop_m), pop_m >= input$pop_min)
  })

  # Indicateurs clés
  output$kpi_total <- renderText({
    paste(format(round(sum(d_ref()$co2, na.rm = TRUE)), big.mark = " "), "Mt")
  })
  output$kpi_top_abs <- renderText({
    d <- d_ref()
    if (nrow(d) == 0) return("-")
    d$country[which.max(d$co2)]
  })
  output$kpi_top_hab <- renderText({
    d <- d_ref_pop()
    if (nrow(d) == 0) return("-")
    d$country[which.max(d$co2_per_capita)]
  })

  # ----- Onglet 1 : Indicateurs -----
  output$top_total <- renderPlotly({
    barres_pays(d_ref(), "co2", "Mt CO₂", couleur = rouge, n = 10)
  })

  output$top_hab <- renderPlotly({
    barres_pays(d_ref_pop(), "co2_per_capita", "t CO₂/hab", couleur = bleu, n = 10)
  })

  output$table_pays <- renderDT({
    d_ref() %>%
      arrange(desc(co2)) %>%
      head(15) %>%
      select(
        Pays = country,
        `Émissions (Mt)` = co2,
        `Par habitant (t)` = co2_per_capita,
        `Cumul depuis 1850 (Gt)` = cumulative_co2,
        `Population (M)` = pop_m
      ) %>%
      mutate(`Cumul depuis 1850 (Gt)` = `Cumul depuis 1850 (Gt)` / 1000) %>%
      datatable(options = list(pageLength = 5, dom = "tp"),
                rownames = FALSE, class = "stripe hover") %>%
      formatRound(c("Émissions (Mt)", "Par habitant (t)", "Cumul depuis 1850 (Gt)", "Population (M)"), 1)
  })

  # ----- Onglet 2 : Période -----
  output$cumul_hist <- renderPlotly({
    req(input$pays)
    d <- co2_data %>%
      filter(country %in% input$pays, annee == input$annee_ref, !is.na(cumulative_co2)) %>%
      mutate(cumul_gt = cumulative_co2 / 1000)
    barres_pays(d, "cumul_gt", "Gt CO₂ cumulés", couleur = bleu, n = length(input$pays))
  })

  # ----- Onglet 3 : Version GoldenViz -----
  output$goldenviz_plot <- renderPlotly({
    d <- d_ref_pop() %>%
      mutate(
        Groupe = ifelse(country %in% input$pays, country, "Autres pays"),
        Info = paste0(
          country, "<br>",
          "Total : ", round(co2, 0), " Mt CO₂<br>",
          "Par hab : ", round(co2_per_capita, 1), " t/hab<br>",
          "Population : ", round(pop_m, 1), " M"
        )
      )

    p <- ggplot(d, aes(x = pop_m, y = co2_per_capita, text = Info)) +
      geom_point(
        data = filter(d, Groupe == "Autres pays"),
        aes(size = co2), color = gris, alpha = 0.55
      ) +
      geom_point(
        data = filter(d, Groupe != "Autres pays"),
        aes(size = co2, color = Groupe), alpha = 0.9
      ) +
      scale_x_log10() +
      scale_y_continuous(limits = c(0, NA)) +
      scale_size_area(max_size = 16, guide = "none") +
      scale_color_manual(values = palette_focus) +
      labs(
        x = "Population en millions (échelle logarithmique)",
        y = "Émissions par habitant (t CO₂/hab, base 0)"
      ) +
      theme_co2 +
      theme(panel.grid.major.x = element_line(color = "#E3E5E8"))

    rendre(p)
  })
}

shinyApp(ui, server)
