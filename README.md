# Lima-et-al.-Sensing-Radius

This folder contains the necessary information to follow along with the analysis in “A generalizable method for measuring sensing radius of autonomous recording units to enhance inferences from passive acoustic monitoring in biodiversity conservation”. Below are descriptions of the data and code. 

Code
R_code.R: Code for the analysis done in the paper. Contains 9 sections walking through each step of the analysis and creation of the figures. If only following along with the manuscripts analysis, skip to halfway through section 2. 

CSV files
1. otay1khz.csv: SNR results for Otay Mesa. Results have been filtered to only included 1khz tones and the first three instances of the playback for each recording session.
2. rgcb1khz.csv: SNR results for Ramona Grasslands Conservation Bank. Results have been filtered to only included 1khz tones and the first three instances of the playback for each recording session.
3. rjer1khz.csv: SNR results for Rancho Jamul Ecological Reserve. Results have been filtered to only included 1khz tones and the first three instances of the playback for each recording session.

Columns of CSVs 1-3
start: Start time of the tone of interest in the recording
end: End time of the tone of interest in the recording
sound.id: identification of the frequency of the sound and the number playback it was. Format is “frequently:1_#”. The number will be 1-3, indicating if it was the 1st, 2nd, or 3rd time the tone was played in that recording session
distance: Distance of the recorder from the start of the transect
moth: ID of the audio moth
transect: Name of the transect where the audio moth was located. Will be the site name and then a 1 or 2
sound.files: Name of the sound file in which the labeled tone can be found
datetime: Date and time the recording took place
bottom.freq: Lower frequency bound for SNR calculations
top.freq: Upper frequency bound for SNR calculations
SNR: Signal to noise ratio of the given tone
frequency: Frequency of the tone (in this data set this will always be 1)

	
4. high_SNR_selection_table.csv: Selection table with annotations for each of the high SNR alarm recordings. Each row is one recording. 
Columns
start: start time of the alarm call within the recording
end: end time of the alarm call within the recording
sound.files: name of the wav file to which the annotations belong
selec: selection number from 1-94. Not necessary for analysis

Zip Files
1. high_SNR_alarm: Zip file of .wav files of high SNR alarm calls.
2. individual_selection_tables: Zip file containing text files of selection tables. Each .txt file is named after a high SNR alarm sample and contains the annotation information for that sample 
