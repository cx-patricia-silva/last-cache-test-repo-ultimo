      PROGRAM MATRIX
      INTEGER A(3,3)
      DO 10 I = 1, 3
        DO 20 J = 1, 3
          A(I,J) = I * J
20      CONTINUE
10    CONTINUE
      PRINT *, A
      END
