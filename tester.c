#include <stdio.h>
#include <stdlib.h>

int main(int argc, char *argv[]) {
	extern int MBPixelCalc(double, double);

	if (argc < 3) {
		printf("Usage: ./tester <x> <y>\n");
		return 1;
	}

	double x = atof(argv[1]);
	double y = atof(argv[2]);

	printf("MBPixelCalc(%f, %f) returned %d.\n", x, y, MBPixelCalc(x, y));

	return 0;
}
