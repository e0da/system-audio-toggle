package devices

// Unavailable properties are omitted; this is a snapshot, not configuration.
#System:   {schemaVersion: 1, defaults: #Defaults, devices: [...#Device]}
#Defaults: {inputUID?: string, outputUID?: string, systemOutputUID?: string}
#Device:   {objectID: uint32, uid?: string, name?: string, manufacturer?: string, modelUID?: string, transport?: uint32, inputChannels?: uint32, outputChannels?: uint32, nominalSampleRate?: number, alive?: bool, running?: bool, memberUIDs?: [...string]}
