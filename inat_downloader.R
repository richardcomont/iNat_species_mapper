setwd("C:/Users/richa/Dropbox/Projects/Stats/RShiny/inat_species_mapper_app") # shiny work laptop

# Load required packages
library(rinat)
library(dplyr)
library(lubridate)
library(readxl)
library(leaflet)
library(htmlwidgets)
library(shiny)
library(sf)

############################################################################################
### Load checklist dataframe (species seen)

checklist <- read_excel("C:/Users/richa/My Drive/checklist.xlsx", sheet = 4)
df1 <- checklist[c(1)]
df2 <- checklist[c(2)]
df3 <- checklist[c(3)]
names(df1) <- c("ScientificName")
names(df2) <- c("ScientificName")
names(df3) <- c("ScientificName")

checklist <- rbind.data.frame(df1, df2, df3)

checklist$ScientificName <- gsub(
  pattern = "^([A-Z][a-z]+) \\([^)]*\\) ([a-z-]+)$",
  replacement = "\\1 \\2",
  x = checklist$ScientificName
)

checklist <- distinct(checklist)
rm(df1, df2, df3)

###########################################################################################
### Define locations as a named list: name = c(lat, lon)

locations <- list(
  home              = c(52.0965385437011,  -2.33425712585449),
  allotment         = c(52.082046508789,   -2.36917114257812),
  office            = c(52.11807896525112, -2.3283528790293944),
  hive              = c(52.19377664698396, -2.2260807762557118),
  Weigh_Inn         = c(58.612034620909725, -3.5496414333227557),
  Spittall          = c(58.47021173182545, -3.480264326099544),
  Aviemore          = c(57.18217827862316, -3.83118429338638)
)

radius     <- 20  # Radius in km
start_date <- as.Date("2020-01-01")
end_date   <- Sys.Date() - 1

###########################################################################################
### Loop: download and filter for each location

results_list <- list()

for (loc_name in names(locations)) {
  
  cat("Downloading:", loc_name, "\n")
  
  lat <- locations[[loc_name]][1]
  lon <- locations[[loc_name]][2]
  
  # Download
  inat_raw <- tryCatch(
    get_inat_obs(
      bounds = c(lat - radius/111, lon - radius/111,
                 lat + radius/111, lon + radius/111),
      maxresults = 10000
    ),
    error = function(e) {
      message("  Failed for ", loc_name, ": ", e$message)
      return(NULL)
    }
  )
  
  Sys.sleep(2)  # pause between requests to avoid hitting iNaturalist rate limits
  
  if (is.null(inat_raw) || nrow(inat_raw) == 0) {
    cat("  No records returned for", loc_name, "\n")
    next
  }
  
  cat("  Downloaded", nrow(inat_raw), "records for", loc_name, "\n")
  
  # Clean, filter, tag with location name
  inat_clean <- inat_raw %>%
    filter(grepl("^[A-Z][a-z]+ [a-z]+( [a-z]+)?$", scientific_name)) %>%  # binomials/trinomials only
    mutate(
      scientific_name = sub("^([A-Z][a-z]+ [a-z]+) [a-z]+$", "\\1", scientific_name)  # trinomial -> binomial
    ) %>%
    filter(!scientific_name %in% checklist$ScientificName) %>%              # remove already-seen
    mutate(
      observed_on = as.Date(observed_on),
      centre = loc_name                                                       # tag with location
    ) %>%
    filter(observed_on >= start_date & observed_on <= end_date)
  
  cat("  Kept", nrow(inat_clean), "new-species records\n")
  results_list[[loc_name]] <- inat_clean
}

###########################################################################################
### Combine all locations, deduplicate, fix iconic_taxon_name

filtered_data_all <- bind_rows(results_list) %>%
  unique() %>%
  mutate(
    iconic_taxon_name = ifelse(
      is.na(iconic_taxon_name) | iconic_taxon_name == "",
      "Unknown",
      iconic_taxon_name
    )
  )

dim(filtered_data_all)
sort(unique(filtered_data_all$scientific_name))

###########################################################################################
### Save

write.csv(filtered_data_all,
          file = "C:/Users/richa/Dropbox/Projects/Stats/RShiny/inat_species_mapper_app/filtered_data.csv",
          row.names = FALSE)

filtered_data <- filtered_data_all  # alias for downstream use

###########################################################################################

# Deploy:
# rsconnect::deployApp("C:/Users/richa/Dropbox/Projects/Stats/RShiny/inat_species_mapper_app")
