# This script processes screenshots from the Mass-Screenshot Debug verb in SS13 into a full map image

# Loosely based on https://github.com/vortex1942/telescience/blob/master/src/tools/PhotoProcessor.py

# This script uses the Pillow library (PIL) install it with pip install pillow

#*****************************************************************
#******ALL .pngs in the rawimages folder will be processed********
#********Exported file may be overwritten in the output***********
#*****************************************************************

from PIL import Image
from os import listdir, path
import sys
if sys.platform == "win32":
    import winreg
else:
    winreg = None

# Selection of Input/Output directories
defaultrawimgdir = path.expanduser("~/Documents/BYOND/screenshots") # default windows
if not path.exists(defaultrawimgdir):
    defaultrawimgdir = path.expanduser("~/BYOND/screenshots") # default lutris?
    if not path.exists(defaultrawimgdir) and winreg:
        try:
            # look up registry key on windows for where the default Documents folder is changed to
            documentskey = winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\User Shell Folders")
            documentsvalue, _ = winreg.QueryValueEx(documentskey, "Personal")
            documentskey.Close()
            defaultrawimgdir = path.abspath(documentsvalue + "/BYOND/screenshots")
        except:
            pass
rawimgdir = ""
if path.exists(defaultrawimgdir):
    print("Directory of RAW images (leave blank to use BYOND/screenshots directory): ")
    rawimgdir = input()
    if rawimgdir == "":
        rawimgdir = defaultrawimgdir
else:
    print("Directory of RAW images: ")
    rawimgdir = input()
if not path.exists(rawimgdir):
    print("Directory could not be found!")
    exit(1)

print("Directory for output image (leave blank to use RAW image directory): ")
imgdir = input()
if imgdir == "":
    imgdir = rawimgdir
elif not path.exists(imgdir):
    print("Directory could not be found!")
    exit(1)

print("Filename for Full Image (E.g. LV624_Complete): ")
exportfilename = input()
if exportfilename == "":
    print("Filename is invalid!")
    exit(1)

print("Values provided after using the Mass-Screenshot verb: ")
gamearguments = input()
gamearguments = gamearguments.split()
if len(gamearguments) != 4:
    print("Invalid arguments!")
    exit(1)
pixelsize = int(gamearguments[3])
halfchunksize = int(gamearguments[2])
width = (int(gamearguments[0]) + halfchunksize - 2)
height = (int(gamearguments[1]) + halfchunksize - 2)
if width < 1 or height < 1 or pixelsize < 1 or halfchunksize < 1 or halfchunksize * 2 >= width or halfchunksize * 2 >= height:
    print("Invalid arguments!")
    exit(1)
width *= pixelsize
height *= pixelsize
halfchunksize *= pixelsize

# Function for saving the image (params: name=Filename, export=Image IMG variable)
def func_exportfullimage(name, export):
    print("SAVING IMAGE")
    file = path.join(imgdir, name+".png")
    print(file)
    file = open(file, "wb")
    export.save(file)

# Where the magic happens, Creates a canvas and pastes RAWimages in a grid fashion
masterexport = Image.new("RGBA", (width,height), color=(0,0,0,255))
imagelist = [file for file in sorted(listdir(rawimgdir), key=lambda x: path.getmtime(path.join(rawimgdir, x))) if file.endswith('.png')]
imagecount = len(imagelist)
chunksize = halfchunksize * 2 - pixelsize
x = fc = 0
y = height - chunksize

# For loop stitches RAw images together
for p in imagelist:
    file = path.join(rawimgdir, p)
    photo = Image.open(file).convert("RGBA")
    #Verbose mode [Iteration]   [Image Coords]  [RAW Filename]
    #print("iter: " f"{fc : >2}", "IMG XY: " f"{x : >4}", f"{y : >4}", "FILE: " f"{p : >13}")
    masterexport.paste(photo, (x, y))
    x += chunksize
    fc += 1
    if x >= width:
        x = 0
        y -= chunksize
        y = max(y, 0)
        progress = fc / imagecount * 100
        print("%.1f" % progress, "%")
    x = min(x, width - chunksize)

func_exportfullimage(exportfilename, masterexport)

# Hopefully you got this far
print("COMPLETED :)")
