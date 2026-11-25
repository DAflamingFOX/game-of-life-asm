CC = gcc
ASFLAGS = -g -Wa,--fatal-warnings
LDFLAGS = -Wl,--fatal-warnings

BUILD_DIR := build
TARGET := $(BUILD_DIR)/game-of-life
SOURCES := main.s random.s grid.s simulation.s io.s
# Convert from source.s to build/out.o
OBJECTS := $(addprefix $(BUILD_DIR)/,$(SOURCES:.s=.o))
# Convert from build/out.o to build/dependency.d
DEPENDENCIES := $(OBJECTS:.o=.d)

# Link the executable
$(TARGET): $(OBJECTS)
	$(CC) $(LDFLAGS) $^ -o $@

# Generate the build directory
$(BUILD_DIR):
	mkdir -p $@

# Assemble object files, additionally will create dependency files
# which are used on subsequent builds
$(BUILD_DIR)/%.o: %.s | $(BUILD_DIR)
	$(CC) $(ASFLAGS) -Wa,--MD,$(@:.o=.d) -c $< -o $@

# Include additional dependency rules from .d files, if present.
-include $(DEPENDENCIES)

# Remove all generated files
.PHONY: clean
clean:
	rm -f $(TARGET) $(OBJECTS) $(DEPENDENCIES)