package db

import (
	"fmt"
	"reflect"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func mongoRegistry() *bson.Registry {
	registry := bson.NewRegistry()
	idType := reflect.TypeOf(model.ID(""))
	registry.RegisterTypeEncoder(idType, bson.ValueEncoderFunc(encodeDomainID))
	registry.RegisterTypeDecoder(idType, bson.ValueDecoderFunc(decodeDomainID))
	registerDocumentCodecs(registry)
	return registry
}

func encodeDomainID(
	_ bson.EncodeContext,
	writer bson.ValueWriter,
	value reflect.Value,
) error {
	id := value.Interface().(model.ID)
	if id.IsZero() {
		return writer.WriteObjectID(bson.NilObjectID)
	}
	objectID, err := bson.ObjectIDFromHex(id.Hex())
	if err != nil {
		return fmt.Errorf("encode domain id %q: %w", id, err)
	}
	return writer.WriteObjectID(objectID)
}

func decodeDomainID(
	_ bson.DecodeContext,
	reader bson.ValueReader,
	value reflect.Value,
) error {
	objectID, err := reader.ReadObjectID()
	if err != nil {
		return fmt.Errorf("decode domain id: %w", err)
	}
	if objectID.IsZero() {
		value.SetString("")
		return nil
	}
	value.SetString(objectID.Hex())
	return nil
}
