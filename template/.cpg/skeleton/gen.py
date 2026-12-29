# Write one random input to standard output. `ac stress` runs this many times.
# Small inputs let naive.cpp finish, and make a failing case easy to read.
import random

n = random.randint(1, 8)
a = [random.randint(1, 10) for _ in range(n)]
print(n)
print(*a)
