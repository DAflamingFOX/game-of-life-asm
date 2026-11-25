# Game of Life

This repository is an implementation of [Conway's Game of Life](https://en.wikipedia.org/wiki/Conway%27s_Game_of_Life) writting in x86-64 assembly.

This project is written for linux x86_64 platforms, and is intended to work with `gcc` version 16.2.1 and `make` version 4.4.1. Other platforms and assembler / linker versions may work.

## Build Instructions

Assuming `gcc` and `make` are on your `PATH`, you can simply run:

```bash
make -j$(nproc)
```

The executable will then be in `./build/game-of-life`

## References

The following references were used while writting the code
- [x86_64 registers](https://math.hws.edu/eck/cs220/f22/registers.html)
- [x86_64 instruction reference](https://www.felixcloutier.com/x86/)

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.