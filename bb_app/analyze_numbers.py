# Open and read the file
file = open('ingest_this.txt', 'r')
lines = file.readlines()
file.close()

# Go through each line
line_number = 1
for line in lines:
    # Split the line into words
    words = line.split()
    
    # Count how many times we find 67
    count = 0
    for word in words:
        if '67' in word:
            count = count + 1
    
    # Print the results
    if count > 0:
        if count == 1:
            print("Line " + str(line_number) + " - 67, 1 time")
        else:
            print("Line " + str(line_number) + " - 67, " + str(count) + " times")
    else:
        print("Line " + str(line_number) + " - No numbers found")
    
    line_number = line_number + 1
