import struct,pathlib
# Four-colour cartridge icon with a pixel E.
rows=["................","..############..",".##############.",".##mmmmmmmmmm##.",".##m########m##.",".##m#wwwww##m##.",".##m#w######m##.",".##m#wwww###m##.",".##m#w######m##.",".##m#wwwww##m##.",".##mmmmmmmmmm##.",".##############.",".###bbbbbbbb###.",".###b#b#b#b####.","..############..","................"]
palette={'.':bytes(4),'#':bytes([55,33,22,255]),'m':bytes([198,239,151,255]),'w':bytes([255]*4),'b':bytes([120,100,65,255])}
n=64
data=struct.pack('<IiiHHIIiiII',40,n,n*2,1,32,0,n*n*4,0,0,0,0)+b''.join(palette[rows[y//4][x//4]] for y in range(n-1,-1,-1) for x in range(n))+bytes(n*n//8)
pathlib.Path('res/app.ico').write_bytes(struct.pack('<HHHBBBBHHII',0,1,1,n,n,0,0,1,32,len(data),22)+data)
