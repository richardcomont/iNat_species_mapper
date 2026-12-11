# iNat_species_mapper
Download (in R) species records from iNaturalist,using a lat/long point and radius, over a specified time period, with a maximum of 10,000 records (inat limitation). Can specify groups if desired.

Once downloaded, clean up names (remove non-binomials, including trinomials and genus or higher). Then compare this list of records against an existing list of species names, in my case a list of species that I have already recorded, to pick out the records of species I have not yet seen.

The remaining records (of unseen species) are passed to an RShiny app where they are displayed on a live map, relative to a dot marking your position. Species points can be clicked to reveal species name, ID grade, and a link to the inat observation page. You can also pick species from a drop-down menu to only display that species on the map.
