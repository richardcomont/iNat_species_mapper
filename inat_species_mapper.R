#### RShiny - selectable all-species dropdown

#setwd("E:/Dropbox/Projects/Stats/RShiny/inat_species_mapper_app") # setwd for working on script - comment out for deployment
#setwd("C:/Users/richa/Dropbox/Projects/Stats/RShiny/inat_species_mapper_app") # setwd (new laptop) for working on script - comment out for deployment
#rsconnect::deployApp(appPrimaryDoc = "inat_species_mapper.R") # deploy to shinyapps.io

####################################################################

library(leaflet)
library(shiny)
library(dplyr)

filtered_data <- read.csv("filtered_data.csv")

####################################################################
# Build grouped species choices
grouped_choices <- split(filtered_data$scientific_name, filtered_data$iconic_taxon_name)
grouped_choices <- lapply(grouped_choices, function(x) sort(unique(x[!is.na(x)])))
grouped_choices <- c("Show all" = "Show all", grouped_choices)

# Build quality grade choices
quality_choices <- c("Show all", sort(unique(filtered_data$quality_grade[!is.na(filtered_data$quality_grade)])))

####################################################################
ui <- fluidPage(
  titlePanel("iNaturalist Unseen Species Map"),
  sidebarLayout(
    sidebarPanel(
      selectInput("species", "Select a species:", 
                  choices = grouped_choices,
                  selected = "Show all"),
      selectInput("quality", "Select a quality grade:",
                  choices = quality_choices,
                  selected = "Show all")
    ),
    mainPanel(
      leafletOutput("map", height = 600)
    )
  )
)

####################################################################
server <- function(input, output, session) {
  filtered_species <- reactive({
    data <- filtered_data %>%
      filter(!is.na(latitude) & !is.na(longitude))
    
    if (input$species != "Show all") {
      data <- data %>% filter(scientific_name == input$species)
    }
    
    if (input$quality != "Show all") {
      data <- data %>% filter(quality_grade == input$quality)
    }
    
    data
  })
  
  output$map <- renderLeaflet({
    data <- filtered_species()
    leaflet(data) %>%
      addTiles() %>%
      addCircleMarkers(
        ~longitude, ~latitude,
        radius = 5,
        color = "darkgreen",
        stroke = FALSE,
        fillOpacity = 0.7,
        popup = ~paste("Species:", scientific_name, "<br>Date:", observed_on, 
                       "<br>Group:", iconic_taxon_name, "<br>Level:", quality_grade, 
                       "<br>Record:", url)
      ) %>%
      htmlwidgets::onRender("
        function(el, x) {
          var map = this;
          var youAreHere = null;
          map.locate({setView: false, maxZoom: 16, watch: true});
          map.on('locationfound', function(e) {
            if (youAreHere) {
              map.removeLayer(youAreHere);
            }
            youAreHere = L.circleMarker(e.latlng, {
              radius: 8,
              color: '#ffffff',
              weight: 2,
              fillColor: '#0066ff',
              fillOpacity: 0.9
            }).addTo(map).bindPopup('You are here');
          });
        }
      ") %>%
      {
        if (nrow(data) > 0) {
          setView(., lng = mean(data$longitude), lat = mean(data$latitude), zoom = 12)
        } else {
          .
        }
      }
  })
}

####################################################################
shinyApp(ui, server)