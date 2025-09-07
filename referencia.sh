#!/bin/bash

# Variável para filtrar por extensão (deixe vazia para processar todos os arquivos)
FILTRO_EXTENSAOB=""
FILTRO_EXTENSAOC="*.mp3"

REFERENCIA="/home/augusto/Dropbox/Audios/"
ORIGEM="/home/augusto/Dropbox/OrderFile/"
DESTINO="/home/augusto/Dropbox/Audios/"
MOVEREFENCIA="/home/augusto/Dropbox/Audios/"
MOVIDO="/home/augusto/Dropbox/Audios/"

echo "📂 Caminhos configurados:"
echo "   Referência: $REFERENCIA"
echo "   Origem: $ORIGEM"
echo "   Destino: $DESTINO"
if [[ -n "$FILTRO_EXTENSAOB" ]]; then
    echo "   Filtro: Apenas arquivos .$FILTRO_EXTENSAOB"
else
    echo "   Filtro: Todos os arquivos"
fi

mkdir -p "$DESTINO"

gerar_nome_unico() {
    local destino_dir="$1"
    local nome_original="$2"
    local base="${nome_original%.*}"
    local ext="${nome_original##*.}"
    local i=1
    local novo_nome="$nome_original"

    while [ -e "$destino_dir/$novo_nome" ]; do
        novo_nome="${base}_$i.$ext"
        ((i++))
    done

    echo "$novo_nome"
}

echo "🔍 Iniciando comparação por hash..."

# Gera lista de hashes da pasta de referência
declare -A HASHES_REFERENCIA

echo "🔍 Carregando hashes da pasta de referência..."

# Monta o comando find com filtro de extensão se necessário
if [[ -n "$FILTRO_EXTENSAO" ]]; then
    FIND_REF_CMD="find \"$REFERENCIA\" -type f -iname \"$FILTRO_EXTENSAOB\""
else
    FIND_REF_CMD="find \"$REFERENCIA\" -type f"
fi

while IFS= read -r REF_FILE; do
    [ ! -f "$REF_FILE" ] && continue
    
    HASH=$(sha256sum "$REF_FILE" 2>/dev/null | awk '{print $1}')
    if [[ -n "$HASH" ]]; then
        HASHES_REFERENCIA["$HASH"]=1
        echo "   Hash carregado: $(basename "$REF_FILE")"
    fi
done < <(eval "$FIND_REF_CMD")

echo "📊 Total de hashes carregados: ${#HASHES_REFERENCIA[@]}"

# Variável para rastrear se algum arquivo foi movido
arquivos_movidos=0

# Agora verifica cada arquivo em ORIGEM com base no hash
echo "🔍 Verificando arquivos na origem..."

# Monta o comando find com filtro de extensão se necessário
if [[ -n "$FILTRO_EXTENSAOC" ]]; then
    FIND_CMD="find \"$ORIGEM\" -type f -iname \"$FILTRO_EXTENSAOC\""
else
    FIND_CMD="find \"$ORIGEM\" -type f"
fi

while IFS= read -r ORIG_FILE; do
    [ ! -f "$ORIG_FILE" ] && continue
    
    HASH=$(sha256sum "$ORIG_FILE" 2>/dev/null | awk '{print $1}')
    
    if [[ -z "$HASH" ]]; then
        echo "⚠️ Erro ao calcular hash: $ORIG_FILE"
        continue
    fi

    if [[ ${HASHES_REFERENCIA["$HASH"]+_} ]]; then
        NOME_ARQUIVO=$(basename "$ORIG_FILE")
        
        # Arquivo já existe na referência - remove o duplicado
        rm "$ORIG_FILE"
        echo "🗑️ Arquivo duplicado removido: $NOME_ARQUIVO"
        echo "   Hash: $HASH"

        arquivos_movidos=1
    else
        echo "✅ Arquivo único encontrado: $(basename "$ORIG_FILE")"
    fi
done < <(eval "$FIND_CMD")

echo "📊 Total de arquivos processados na origem"
#arquivos_movidos=0

if [[ "$arquivos_movidos" -eq 0 ]]; then
    echo "🔍 Buscando 10 arquivos únicos por hash..."
    
    # Array para armazenar hashes já processados
    declare -A HASHES_PROCESSADOS
    arquivos_selecionados=0
    max_arquivos=10
    
    # Busca arquivos ordenados por tamanho (maiores primeiro)
    # Monta o comando find com filtro de extensão se necessário
    if [[ -n "$FILTRO_EXTENSAOC" ]]; then
        FIND_CMD="find \"$ORIGEM\" -type f -iname \"$FILTRO_EXTENSAOC\" -printf '%s %p\n'"
    else
        FIND_CMD="find \"$ORIGEM\" -type f -printf '%s %p\n'"
    fi
    
    while IFS= read -r ARQ; do
        [[ $arquivos_selecionados -ge $max_arquivos ]] && break
        
        if [[ -f "$ARQ" ]]; then
            HASH=$(sha256sum "$ARQ" | awk '{print $1}')
            
            # Verifica se o hash já foi processado
            if [[ ! ${HASHES_PROCESSADOS["$HASH"]+_} ]]; then
                NOME_ARQUIVO=$(basename "$ARQ")
                
                # Verifica se o arquivo tem "Yu Yu Hakusho" ou "Cowboy Bebop" no nome
                case "$NOME_ARQUIVO" in
                    *"Yu Yu Hakusho"*)
                        DIR_HASH="$MOVIDO/Yu Yu Hakusho/"
                        ;;
                    *"Cowboy Bebop"*)
                        DIR_HASH="$MOVIDO/Cowboy Bebop/"
                        ;;
                    *"Beast Machines"*)
                        DIR_HASH="$MOVIDO/Beast Machines/"
                        ;;
                    *)
                        # Extrai a extensão do arquivo
                        EXTENSAO="${NOME_ARQUIVO##*.}"
                        # Converte para maiúscula para padronizar
                        EXTENSAO=$(echo "$EXTENSAO" | tr '[:lower:]' '[:upper:]')
                        DIR_HASH="$MOVIDO/pendente/$EXTENSAO/"
                        ;;
                esac
                
                mkdir -p "$DIR_HASH"
                NOME_UNICO=$(gerar_nome_unico "$DIR_HASH" "$NOME_ARQUIVO")
                
                mv "$ARQ" "$DIR_HASH/$NOME_UNICO"
                arquivos_selecionados=$((arquivos_selecionados + 1))
                echo "📁 Arquivo único movido ($arquivos_selecionados/100): $DIR_HASH/$NOME_UNICO"
                echo "   Hash: $HASH"
                
                # Marca o hash como processado
                HASHES_PROCESSADOS["$HASH"]=1
            else
                echo "⚠️ Hash duplicado ignorado: $HASH"
            fi
        fi
    done < <(eval "$FIND_CMD" | sort -nr | cut -d' ' -f2-)
    
    if [[ $arquivos_selecionados -eq 0 ]]; then
        echo "⚠️ Nenhum arquivo único encontrado para mover."
    else
        echo "✅ Total de arquivos únicos movidos: $arquivos_selecionados"
    fi
fi


echo "✅ Organização concluída por hash."