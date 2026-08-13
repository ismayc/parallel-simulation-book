def rotr8(x, r):
    r %= 8
    return ((x >> r) | (x << (8 - r))) & 0xff


class PCG8:
    def __init__(self, seed=0, inc=1, mult=141):
        self.state = seed & 0xff
        self.inc = inc & 0xff
        self.mult = mult & 0xff

        if self.inc % 2 == 0:
            raise ValueError("inc must be odd")

    def random(self):
        oldstate = self.state
        self.state = (self.mult * oldstate + self.inc) & 0xff
        xorshifted = ((oldstate >> 3) ^ oldstate) & 0xff
        rot = (oldstate >> 5) & 0x7
        return rotr8(xorshifted, rot)