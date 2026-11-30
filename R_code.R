#The following code outlines steps taken in "A generalizable method for measuring sensing radius of autonomous recording units 
#to enhance inferences from passive acoustic monitoring in biodiversity conservation" from [    ] et al.
#If using data from the publication, skip to the second half of section two

#Load necessary packages
#If some packages need to be installed use install.packages("name of package)
library(tidyverse)
library(warbleR)
library(ggplot2)
library(ggthemes)
library(baRulho)

#================================================================
#1. Generating sound file of tones for playback experiment
#================================================================

#List of frequencies to be generated (in kHz)
hz_list <- c(0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5, 5.5, 6, 
             7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20)

#Generating .wav file
test_tones <- synth_sounds(
  replicates = 3,
  frequencies = hz_list,
  durations = c(2),
  nharmonics = 1,
  fm= FALSE,
  am = FALSE,
  mar = 0.5,
  shuffle = FALSE,
  sampling.rate = 48
)

#Creating master sound file (adds start and end markers), writes file to computer in the working directory
master_annotations <- master_sound_file(
  test_tones,
  file.name = "test_tones_barulho"
)

write.csv(master_annotations, "csv save path")

#Optional: creating a final file that alternates the tone file with silence

#Read back in wav file that was just made
wav_chunk <- readWave("test_tones_barulho.wav")

#Create silent file
silent_chunk <- silence(duration = 2.1234, from = 0, samp.rate = 48000, bit = 16, xunit = "time", stereo = FALSE, pcm = TRUE)

#Combining repetitions of tones and silence to make a final wav file
final_wav <- bind(wav_chunk, silent_chunk, wav_chunk, silent_chunk, wav_chunk)

writeWave(final_wav, "test_tones_barulho_copy.wav")

#================================================================
#2. Finding start and end markers and calculating SNR
#================================================================
#Find markers for a file
#file_list should be a vector that contains the names of the files of re-recorded tones
#master_annotations is a selection table of the annotations in the master sound file (generated above when the master sound file is generated)
file_markers <- find_markers(master_annotations, markers = c("start_marker", "end_marker"), test.files = file_list, path = "path to sound files of rerecorded tones")

#Aligning the rest of the times to the markers
align_file_markers <- align_test_files(master_annotations, b010_markers, path = "path to sound files")

#Due to the number and size of audio files, we are not able to publish the raw data. 
#Below, we walk through the general steps in calculating SNR
#To follow along with the rest of the code, we provide .csv tables of the SNR data for our three sites as well as the .wav files for high SNR recordings

#For each site to calculate SNR we used the following steps, leveraging sig2noise from warbleR:
path2files <- "path to the sound files"
testfile <- "path to selection table containing labels for the sound files"
SNR <- sig2noise(x = testfile, path = path2files, mar = 0.1)

#############################################################
#IF FOLLOWING ALONG WITH DATA FROM THE PUBLICATION, START HERE
#############################################################

#We filtered for the first three SNR replicates of each tone frequency at each time point to ensure no data were cut off when 
#the murremaid auto shut off its speaker after 8 minutes. We also filtered out the start and end markers and only included the 
#1khz data, which is the frequency we were interested in
#The resulting data sets are read in below
rjer1khz <- read.csv("path to rjer1khz file", header = TRUE)
rgcb1khz <- read.csv("path to rgcb1khz file", header = TRUE)
otay1khz <- read.csv("path to otay1khz file", header = TRUE)

#================================================================
#3. Calculate the mean highest SNR for the signal of interest
#================================================================
#Outside of R in a program like Raven, create a table with details about the labels annotating the vocalizations in each of the high SNR files 
#For high SNR files from the article, we provide a folder of .txt files with this information (folder called "individual_selection_tables")
#as well as a .csv file with all the information combined into one table (high_SNR_selection_table.csv)
#If making your own table, ensure that table matches formatting requirements for a selection table
#See baRulho/warbleR documentation for what a selection table should look like

#Read in csv selection table
test_table <- read.csv("path to high_SNR_selection_table.csv")

#Use selection table to calculate SNR for folder of high SNR alarm recordings from nests
SNR_table <- sig2noise(test_table,path = "path to folder of high SNR alarm wav files", mar = 0.1)

#Once you have the SNR for each, you can run them through your detector of choice. 
#If any have a very low confidence score in their ID, you may chose to exclude them based on a threshold (we used 0.8)

#Calculate mean highest SNR of your sound of interest
SNR_average <- SNR_table %>% summarise(mean_SNR = mean(SNR))

#================================================================
#4. Determining the frequency most similar to the signal of interest
#================================================================

#List high SNR alarm files
dfreq_wavs_alarm <- list.files("path to folder of high SNR alarm wav files", full.names = TRUE)

#Make a data frame 
alarm_dfreq_table <- data.frame(x = numeric(), y = numeric())

#Fill in the data frame with dominant frequency information at each time point in each recording
for (i in 1:length(dfreq_wavs_alarm)){
  plot_points <- dfreq(read_wave(dfreq_wavs_alarm[i]), plot = FALSE)
  alarm_dfreq_table <-rbind(alarm_dfreq_table, plot_points)
}

#Most sound files have excess noise in very low frequencies that are not biologically relevant in most cases
#We filter out biologically unimportant sounds below 300Hz - this may need to be adjusted based on your sound of interest
filtered_alarm_dfreq_table <- alarm_dfreq_table[alarm_dfreq_table$y >=0.3, ]

#Look at histogram of data to see where the first (lowest) peak of dominant frequencies occurs
hist(filtered_alarm_dfreq_table$y,xlim = c(0,6), breaks = 40, xlab = "Dominant Acoustic Frequency (kHz)", main = "Alarm Calls")

#examine the dominant frequency points of one file at a time
dfreq(read_wave(dfreq_wavs_alarm[1]))
abline(h = c(1,2,3,4,5))

#================================================================
#5. Creating files with artificially added noise
#================================================================

#This section of code uses system() to run SoX, which incrementally adds white noise to the files and generates a new, noisy file for each increment
#These files are saved in new folders with the amount of noise added as part of the file name
#Follow instructions online to install SoX for your operating system

#Make a list of high SNR files
wav_list <- list.files(path = "path to folder with high SNR wav files in it ", pattern = ".wav", ignore.case = TRUE)

#Create sequence of increments for adding noise
amp_list <- seq(0, 5, 0.01)

#Add noise to the high SNR files using increments established above
for (i in 1:length(wav_list)) {
  
  audio_data <- paste0("path to folder with high SNR alarm calls. Include slash at end",wav_list[i])
  
  #A new folder will be created for each original file. 
  #In the folder every new noisy file created from the original file will be stored
  directory <- paste0("Path to folder where you would like to output folders of noisy wav files. Include slash at end", str_sub(wav_list[i], 0, -5))
  dir.create(directory)
  
  #Run SoX
  for (j in amp_list) {
    system(paste("cd", directory))
    system( paste0("sox ", audio_data, " -p synth whitenoise vol ", j, " | sox -m ", audio_data, " - ", directory, "/addednoise_" ,j, ".wav"))
  }
}

#================================================================
#6. Calculating SNR for noisy files and relating it to output from birdnet
#================================================================
#code in this section partially created with Gemini 3.5 Flash

#To calculate SNR for each noisy recording, you will need a selection table detailing the annotations for each file
#in the noisy_list_maker function, directory is a path to a folder that contains folders, each named after a high SNR alarm file. In each of these subfolders
#there are .wav files of the noisy files created in the previous step
#selec_directory is the path to the folder containing individual selection tables for each of the high SNR alarm files

noisy_list_maker <- function(directory, selec_directory){

  #List noisy files
  listofdirs <- dir(directory, full.names = FALSE)
  txt<-list.files(path = file.path(selec_directory), pattern = ".txt", full.names = TRUE)

#Take list of files and make a csv file with selection information that can be used for SNR calculations
  for (k in listofdirs) {
    txt1 <- subset(txt, grepl(k, txt, ignore.case = TRUE))
    if (length(txt1) != 1) {
      warning(paste("Skipping", k))
      next
    }
    txt_ref <- read.table(txt1, header = TRUE, sep = "\t" )
    files_in_loop <- list.files(path = file.path(directory, k), pattern = ".wav", ignore.case = TRUE)
    files_in_loop1 <- data.frame(files_in_loop)
    colnames(files_in_loop1) <- "sound.files"
    files_in_loop1$selec <- NA
    files_in_loop1$selec <- seq_len(nrow(files_in_loop1))
    
    files_in_loop1$start <- txt_ref$Begin.Time..s.
    files_in_loop1$end <- txt_ref$End.Time..s.
    write.csv(files_in_loop1, paste0(directory,"/",k, "/files_list.csv"))
  }
}

noisy_list_maker("path to folder containing folders of noisy samples", "path to folder of individual selection tables")

#After noisy samples are generated, they should be run through birdnet and results for each folder of noisy samples should be combined into one csv

#The following lines of code take the selection table generated by noisy_list_maker, information on the noisy files, and birdnet results for those files
#and makes a csv combining this information to give the SNR and birdnet results for each noisy file
test_table <- read_csv("path to csv selection table listing the .wav files in a folder of noisy files and their annotations- generated in previous function")
folder_of_samples <- paste0("path to folder of noisy .wav files")
all_birdnet_results <- read.csv("path to csv of birdnet results for all the noisy files in all folders combined into one csv")
folder_of_noisy_files <- ("name of the specific folder of noisy files you want to look at")
birdnet_table <-  all_birdnet_results[grepl(folder_of_noisy_files, all_birdnet_results$File, ignore.case = TRUE),]

#Calculate SNR
SNR_table <- sig2noise(test_table,path = folder_of_samples, mar = 0.1)

#Combine birdnet results with SNR results
SNR_table$added_vol <- str_match(SNR_table$sound.files, "_(.*?).wav")[,2]
SNR_table <- SNR_table[, c(2:7)]
birdnet_table$added_vol <- str_match(birdnet_table$File, "addednoise_(.*?).wav")[,2]

#Add a column of whether birdnet correctly identified the recording (yes/no). Fill in scientific name for your bird species of interest below
birdnet_table <- birdnet_table[, c(3,5,7)] %>%  mutate(type = case_when(Scientific.name == "scientific name of species of interest" ~ "yes", TRUE ~ "no"))

threshold <- #Enter confidence score threshold you prefer
birdnet_SNR_table <- left_join(SNR_table, birdnet_table, by = "added_vol")
birdnet_SNR_table$added_vol <- as.numeric(birdnet_SNR_table$added_vol) 
birdnet_SNR_table_sub <- subset(birdnet_SNR_table, Confidence > threshold)

#Save final table automatically gets stored in the folder of noisy .wav files
write.csv(birdnet_SNR_table_sub, paste0(folder_of_samples, "/SNR_results",threshold,".csv"))

#to visualize these results, see section 9 for code for each figure

#================================================================
#7. Finding lowest SNR for which birdnet meets the confidence score threshold for each alarm recording
#================================================================
#This code section partially created with Gemini 3.5 Flash

threshold = 0.8#insert confidence threshold of interest

#Create a list of all the SNR results files - this is recursive so it will go into all subfolders to look for the .csv files generated in line 231
file_paths <- list.files(path = "path to folder containing folders of noisy files", 
                         pattern = paste0("SNR_.*csv"), 
                         full.names = TRUE, 
                         recursive = TRUE)

#Combine the data from the files listed above  
combined_data <- file_paths %>% 
  set_names() %>% 
  map_dfr(read_csv, .id = "source_path")  %>%
  mutate(file = basename(dirname(source_path)))

#Filter the results in the combined data based on a confidence threshold
filtered_BN_SNR<- combined_data %>% 
  filter(
    Confidence >= 0.8
  )

#Extract the lowest SNR where the species is correctly detected
lowest_SNR_confident_detections <- filtered_BN_SNR %>% group_by(file) %>% 
  summarize(min_SNR = min(SNR, na.rm = TRUE))

#Take the mean of the lowest SNRs where the species is correctly detected
mean(lowest_SNR_confident_detections$min_SNR)



#================================================================
#8. Quantifying change in SNR over distance for a tone and then adjusting for the species of interest
#================================================================
#This code section partially created with Gemini 3.5 Flash

#Decide on a model which best describes your data modeling SNR over distance for a specific tone
#We recommend exploring different models and deciding what is best for your specific data, but here we use a loess approach as an example
rj1_model <- loess(SNR ~ distance, data = rjer1khz)
otay1_model <- loess(SNR ~ distance, data = otay1khz)
rgcb1_model <- loess(SNR ~ distance, data = rgcb1khz)

#Check model details
model <- rj1_model
summary(model)

#Create x and y values to describe the line of the model
x_range <- seq(0, 250, length.out = 1000)
y_pred <- predict(model, newdata = data.frame(distance = x_range))

#Moving the line based on the starting volume of your sound
#Input needs 1) a data frame with x and y values which describe the line of the model as well as 
#2) the species snr at 0m (the species max SNR, calculated above)

SNR_curve_move <- function(species_at_0m, snr_curve) {
  tone_at_0m <- snr_curve %>%
    filter(x == 0) %>%
    pull(y)
  snr_curve$new_y <- 20*log10( (((10^(species_at_0m/20)-1)/(10^(tone_at_0m/20)-1))*(10^((snr_curve$y)/20)-1)) +1 )
  return(snr_curve)
}
x <- x_range
y <- y_pred

#SNR value of the specific call of interest at 0m
species_at_0m <- #insert max SNR of species

#vector of SNR values that make up the model curve of the original plot
snr_curve <- data.frame(x, y)

new_curve_df <- SNR_curve_move(species_at_0m, snr_curve)

#Find the X where Y hits your threshold 
target_y <- #insert SNR value of interest
  
#Find the x-value where the predicted y is closest to our target
intercept_x <- x_range[which.min(abs(new_curve_df$new_y - target_y))]

#Graph the data from the tone of interest and from the new adjusted species specific data
{
  ggplot(new_curve_df, aes(x = x)) +
    geom_line(aes(y = y, color = "Original Data"), linewidth = 1) + 
    geom_line(aes(y = new_y, color = "Adjusted Species Data"), linewidth = 1) + 
    
    geom_hline(yintercept = target_y, linetype = "dashed", alpha = 0.8) +
    annotate("text", x = max(new_curve_df$x), y = target_y, label = paste("SNR =", target_y), 
             family = "serif", size = 5, vjust = -1, hjust = 1) +
    geom_vline(xintercept =intercept_x, linetype = "dashed", alpha = 0.8) +
    annotate("text", x = 79, y = max(new_curve_df$y), label = paste0("Distance = ", round(intercept_x, digits = 1), "m"), 
             family = "serif", size = 5, vjust = -0.5, hjust = -0.1) +
    scale_color_manual(name = NULL, values = c("Original Data" = "lightblue", 
                                               "Adjusted Species Data" = "darkred")) +
    xlab("Distance from sound source") +
    ylab("SNR") +
    labs(title = "Site")+
    theme_light() +
    theme(
      text = element_text(family = "serif", size = 16,),
      legend.position = c(0.95, 0.95),
      legend.justification = c("right", "top"),
      legend.background = element_rect(fill = alpha("white", 0.5)), 
      legend.text = element_text(size = 16), 
      plot.title = element_text(size = 18,hjust = 0.5),
    )
}

#================================================================
#9. Code for figures in the publication
#================================================================

######Spectrograms for conceptual figure######
specA <- spectro(read_wave("Path to .wav file"), cexlab = 1.3, cexaxis = 1.2, scalecexlab = 1.2, family = "serif")
specB <- spectro(read_wave("Path to noisy .wav file"), cexlab = 1.3, cexaxis = 1.2, scalecexlab = 1.2, family = "serif")

######Spectrograms for SNR figure######
spec1 <- spectro(read_wave("Path to noisy .wav file"), cexlab = 1.3, cexaxis = 1.2, scalecexlab = 1.2, family = "serif")
spec2 <- spectro(read_wave("Path to .wav file"), cexlab = 1.3, cexaxis = 1.2, scalecexlab = 1.2, family = "serif")

######Did birdnet label it as BUOW figure######
#Takes table summarizing SNR of recordings with added noise. Each row is a sound file. 
#Contains columns for SNR and column of yes/no indicating if birdnet classified it as a burrowing owl
birdnet_SNR_table_sub <- read.csv("Path to .csv file") #This was created in section 6 
#graph
color_pal <- c("Yes" = "#005AB5", "No" = "#DC3220")
ggplot(birdnet_SNR_table_sub, aes(x=SNR, y=type,color=type)) +
  scale_x_reverse()+
  geom_point()+
  xlim(2,0) +
  guides(size = "none") +
  xlab("SNR") +
  scale_color_manual(values = color_pal) +
  ylab("Did BirdNET label the call as BUOW?") +
  theme_gray(base_size = 16) +
  theme(text = element_text(family = "serif"))

#######Code to make frequency waves in experimental setup figure######
##This code section created with Gemini 3.5 Flash
time <- seq(0, 1, length.out = 1000)
signal <- sin(2 * pi * 1 * time)
par(mar = c(0, 0, 0, 0), bg = NA) 
plot(time, signal, 
     type = "l", 
     lwd = 50,
     ann = FALSE,   
     axes = FALSE,  
     frame.plot = FALSE)



