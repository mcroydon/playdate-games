GAMES := dead-reckoning gnomon broadsheet interference bolo

.PHONY: all build dist test clean

all: build

build:
	@for g in $(GAMES); do $(MAKE) -C $$g build; done

dist:
	@for g in $(GAMES); do $(MAKE) -C $$g dist; done

test:
	@for g in $(GAMES); do echo "=== $$g ===" && $(MAKE) -C $$g test; done

clean:
	@for g in $(GAMES); do $(MAKE) -C $$g clean; done
