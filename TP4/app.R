library(shiny)
library(dplyr)
library(ggplot2)
library(scales)
library(jsonlite)

url <- "https://opendata.agenceore.fr/data-fair/api/v1/datasets/6l33py6xpnaolvzkckzkhcic/lines?size=10000&select=annee,filiere,code_grand_secteur,nom_departement,nom_region,conso_totale_mwh,nb_sites"
pages <- list()
i <- 1

while (!is.null(url)) {
  res <- fromJSON(url)
  pages[[i]] <- res$results
  url <- res[["next"]]
  i <- i + 1
}

df_energie <- bind_rows(pages) %>%
  transmute(
    Annee   = as.integer(annee),
    Filiere = ifelse(filiere == "Electricité" | filiere == "Electricite", "Electricité", "Gaz"),
    Secteur = paste0(toupper(substr(code_grand_secteur, 1, 1)), tolower(substr(code_grand_secteur, 2, nchar(code_grand_secteur)))),
    Dept    = trimws(nom_departement),
    Region  = trimws(nom_region),
    Conso   = as.numeric(conso_totale_mwh),
    Nb_PDL  = as.numeric(nb_sites)
  ) %>%
  filter(!is.na(Annee), !is.na(Filiere), !is.na(Secteur), !is.na(Dept), !is.na(Conso), Dept != "")

rm(pages, res)
gc()

couleurs_filiere <- c("Electricité" = "#0072B2", "Gaz" = "#D55E00")

ui <- fluidPage(
  titlePanel("Consommation d'électricité et de gaz en France (Agence ORE)"),
  p("Comment la consommation énergétique évolue-t-elle selon les territoires, les secteurs d'activité et les années ?"),
  
  sidebarLayout(
    sidebarPanel(
      width = 3,
      h4("Filtres"),
      
      sliderInput(
        "annees",
        "Période :",
        min = min(df_energie$Annee),
        max = max(df_energie$Annee),
        value = c(min(df_energie$Annee), max(df_energie$Annee)),
        step = 1,
        sep = ""
      ),
      
      checkboxGroupInput(
        "filieres",
        "Filière énergétique :",
        choices = sort(unique(df_energie$Filiere)),
        selected = sort(unique(df_energie$Filiere))
      ),
      
      checkboxGroupInput(
        "secteurs",
        "Secteur d'activité :",
        choices = sort(unique(df_energie$Secteur)),
        selected = sort(unique(df_energie$Secteur))
      ),
      
      selectInput(
        "region",
        "Région :",
        choices = c("Toutes les régions", sort(unique(na.omit(df_energie$Region)))),
        selected = "Toutes les régions"
      ),
      
      hr(),
      
      radioButtons(
        "unite_dept",
        "Comparaison des départements :",
        choices = c(
          "Volume total (GWh)" = "brut",
          "Moyenne par site (MWh)" = "normalise"
        ),
        selected = "brut"
      )
    ),
    
    mainPanel(
      width = 9,
      
      fluidRow(
        column(4, wellPanel(h5("Consommation totale (dernière année)"), h3(textOutput("kpi_total")))),
        column(4, wellPanel(h5("Part de l'électricité"), h3(textOutput("kpi_elec")))),
        column(4, wellPanel(h5("Part du gaz"), h3(textOutput("kpi_gaz"))))
      ),
      
      tabsetPanel(
        tabPanel(
          "Évolution par année",
          br(),
          plotOutput("graph_temps", height = "400px"),
          br(),
          p("L'électricité reste la première source d'énergie sur toute la période. On observe un creux en 2020 lié au ralentissement d'activité, puis une baisse nette à partir de 2022 sur les deux filières, en particulier sur le gaz naturel.")
        ),
        
        tabPanel(
          "Répartition par secteur",
          br(),
          plotOutput("graph_secteur", height = "400px"),
          br(),
          p("Le résidentiel et l'industrie concentrent l'essentiel des volumes. L'industrie consomme majoritairement du gaz pour ses besoins thermiques, tandis que le résidentiel et le tertiaire reposent surtout sur l'électricité.")
        ),
        
        tabPanel(
          "Comparaison par département",
          br(),
          plotOutput("graph_dept", height = "450px"),
          br(),
          p("En volume brut, les départements les plus peuplés ou fortement industrialisés arrivent en tête. Ramener la consommation au nombre de sites permet de corriger l'effet démographique et de mettre en avant les territoires à forte densité industrielle.")
        )
      )
    )
  )
)

server <- function(input, output) {
  
  donnees_filtrees <- reactive({
    req(input$annees, input$filieres, input$secteurs)
    d <- df_energie %>%
      filter(
        Annee >= input$annees[1],
        Annee <= input$annees[2],
        Filiere %in% input$filieres,
        Secteur %in% input$secteurs
      )
    if (input$region != "Toutes les régions") {
      d <- d %>% filter(Region == input$region)
    }
    d
  })
  
  donnees_derniere_annee <- reactive({
    req(input$annees)
    donnees_filtrees() %>% filter(Annee == input$annees[2])
  })
  
  output$kpi_total <- renderText({
    tot <- sum(donnees_derniere_annee()$Conso, na.rm = TRUE) / 1000
    paste(format(round(tot, 0), big.mark = " "), "GWh")
  })
  
  output$kpi_elec <- renderText({
    d <- donnees_derniere_annee()
    tot <- sum(d$Conso, na.rm = TRUE)
    elec <- sum(d$Conso[d$Filiere == "Electricité"], na.rm = TRUE)
    if (tot > 0) paste0(round(elec / tot * 100, 1), " %") else "0 %"
  })
  
  output$kpi_gaz <- renderText({
    d <- donnees_derniere_annee()
    tot <- sum(d$Conso, na.rm = TRUE)
    gaz <- sum(d$Conso[d$Filiere == "Gaz"], na.rm = TRUE)
    if (tot > 0) paste0(round(gaz / tot * 100, 1), " %") else "0 %"
  })
  
  output$graph_temps <- renderPlot({
    d <- donnees_filtrees() %>%
      group_by(Annee, Filiere) %>%
      summarise(Conso_TWh = sum(Conso, na.rm = TRUE) / 1e6, .groups = "drop")
    
    ggplot(d, aes(x = Annee, y = Conso_TWh, color = Filiere, group = Filiere)) +
      geom_line(linewidth = 1.2) +
      geom_point(size = 3) +
      scale_color_manual(values = couleurs_filiere) +
      scale_x_continuous(breaks = unique(d$Annee)) +
      scale_y_continuous(limits = c(0, NA), labels = label_number(big.mark = " ")) +
      labs(
        title = "Évolution de la consommation annuelle (en TWh)",
        x = "Année",
        y = "Consommation (TWh)",
        color = "Filière"
      ) +
      theme_minimal(base_size = 14)
  })
  
  output$graph_secteur <- renderPlot({
    req(input$annees)
    d <- donnees_derniere_annee() %>%
      group_by(Secteur, Filiere) %>%
      summarise(Conso_GWh = sum(Conso, na.rm = TRUE) / 1000, .groups = "drop")
    
    ordre <- d %>%
      group_by(Secteur) %>%
      summarise(total = sum(Conso_GWh)) %>%
      arrange(total) %>%
      pull(Secteur)
    
    d$Secteur <- factor(d$Secteur, levels = ordre)
    
    ggplot(d, aes(x = Secteur, y = Conso_GWh, fill = Filiere)) +
      geom_col(position = "dodge", width = 0.7) +
      coord_flip() +
      scale_fill_manual(values = couleurs_filiere) +
      scale_y_continuous(limits = c(0, NA), labels = label_number(big.mark = " ")) +
      labs(
        title = paste("Consommation par secteur en", input$annees[2], "(en GWh)"),
        x = "",
        y = "Consommation (GWh)",
        fill = "Filière"
      ) +
      theme_minimal(base_size = 14)
  })
  
  output$graph_dept <- renderPlot({
    req(input$annees)
    d <- donnees_derniere_annee() %>%
      group_by(Dept) %>%
      summarise(
        Conso_MWh = sum(Conso, na.rm = TRUE),
        Nb_PDL = sum(Nb_PDL, na.rm = TRUE),
        .groups = "drop"
      )
    
    if (input$unite_dept == "brut") {
      d <- d %>%
        mutate(Valeur = Conso_MWh / 1000) %>%
        arrange(desc(Valeur)) %>%
        slice_head(n = 15)
      titre <- paste("Top 15 des départements - Consommation totale en", input$annees[2], "(GWh)")
      axe_y <- "Consommation totale (GWh)"
    } else {
      d <- d %>%
        filter(Nb_PDL > 0) %>%
        mutate(Valeur = Conso_MWh / Nb_PDL) %>%
        arrange(desc(Valeur)) %>%
        slice_head(n = 15)
      titre <- paste("Top 15 des départements - Consommation moyenne par site en", input$annees[2], "(MWh/site)")
      axe_y <- "Consommation moyenne par site (MWh)"
    }
    
    d$Dept <- factor(d$Dept, levels = rev(d$Dept))
    
    ggplot(d, aes(x = Dept, y = Valeur, fill = Valeur)) +
      geom_col(width = 0.75) +
      coord_flip() +
      scale_fill_distiller(palette = "Blues", direction = 1) +
      scale_y_continuous(limits = c(0, NA), labels = label_number(big.mark = " ")) +
      labs(
        title = titre,
        x = "",
        y = axe_y
      ) +
      theme_minimal(base_size = 14) +
      theme(legend.position = "none")
  })
}

shinyApp(ui = ui, server = server)