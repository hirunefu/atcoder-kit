# Judge for an interactive problem. `ac interactive` connects it to your solution: standard input
# is what the solution prints, and standard output is what the solution reads.
# Exit with 0 if the answer is correct, and with another code if not.
# The first argument is the path of the .in file of the test case.
import sys

def send(*args):
    print(*args, flush=True)

def main():
    with open(sys.argv[1]) as f:
        secret = int(f.read().split()[0])
    send(100)  # Example: tell the solution the constraint of the problem
    for _ in range(10):
        query = input().split()
        if query[0] == "!":
            sys.exit(0 if int(query[1]) == secret else 1)
        x = int(query[1])
        send("<" if secret < x else ">=")
    sys.exit(1)

main()
